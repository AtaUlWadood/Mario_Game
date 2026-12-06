;==============================================================
; hero.asm : Mario
;   UpdateHero, HeroWallAt, DrawHero, UpdateCamera, ResetHero,
;   GrowHero, ShrinkHero, HurtHero
; Positions are world pixels (hero_x, hero_y = top-left of the
; sprite). Small Mario is 16 tall, Super Mario 32 (hero_h).
; Hitbox: x+HB_LEFT..x+HB_RIGHT, y..y+hero_h-1.
;==============================================================

hero_sprites:                   ; small Mario
    dw spr_mario_stand          ; pose 0
    dw spr_mario_run            ; pose 1
    dw spr_mario_jump           ; pose 2
hero_sprites_big:               ; Super Mario
    dw spr_super_stand
    dw spr_super_run
    dw spr_super_jump


;==============================================
; Name     : UpdateHero
; Purpose  : one frame of Mario: keys -> speed, jump, gravity,
;            move one axis at a time with tile collision,
;            level edges and the pose for drawing
; Inputs   : key_state, hero_*, camera_x
; Outputs  : hero_* updated (may call HitBlock)
; Changes  : none
;==============================================

UpdateHero:
    push ax
    push bx
    push dx

    cmp word [hurt_timer], 0    ; blinking after a hit counts down
    je .not_hurt
    dec word [hurt_timer]
.not_hurt:

    ; ---- 1. horizontal speed from the arrow keys ----

    mov bx, WALK_SPEED          ; BX = top speed
    mov al, [key_state + KEY_SHIFT]
    or al, [key_state + KEY_RSHIFT]     ; either Shift key runs
    jz .have_max
    mov bx, RUN_SPEED

.have_max:
    mov ax, [hero_vx]
    cmp byte [key_state + KEY_RIGHT], 0
    je .not_right

    mov byte [hero_face], 0     ; face right
    add ax, ACCEL
    cmp ax, 0
    jge .clamp_right
    add ax, ACCEL               ; still moving left: brake faster
.clamp_right:
    cmp ax, bx
    jle .vx_done
    mov ax, bx
    jmp .vx_done

.not_right:
    cmp byte [key_state + KEY_LEFT], 0
    je .friction

    mov byte [hero_face], 1     ; face left
    sub ax, ACCEL
    cmp ax, 0
    jle .clamp_left
    sub ax, ACCEL               ; still moving right: brake faster
.clamp_left:
    neg bx
    cmp ax, bx
    jge .vx_done
    mov ax, bx
    jmp .vx_done

.friction:                      ; no key: slow down toward 0
    cmp ax, 0
    je .vx_done
    jg .slow_right
    add ax, FRICTION
    jmp .vx_done
.slow_right:
    sub ax, FRICTION

.vx_done:
    mov [hero_vx], ax

    ; ---- 2. jump (Space or Up), only from the ground ----

    xor al, al                          ; AL = 1 if a jump key was pressed
    push word KEY_SPACE
    call TakeKeyHit
    adc al, 0
    push word KEY_UP
    call TakeKeyHit
    adc al, 0
    test al, al
    jz .jump_done
    cmp byte [hero_ground], 1           ; no double jump
    jne .jump_done
    mov word [hero_vy], JUMP_SPEED
    mov byte [hero_ground], 0

.jump_done:

    ; variable height: key released while rising fast -> cut

    mov al, [key_state + KEY_SPACE]
    or al, [key_state + KEY_UP]         ; AL = jump key held
    jnz .gravity
    cmp word [hero_vy], JUMP_CUT
    jge .gravity
    mov word [hero_vy], JUMP_CUT

    ; ---- 3. gravity ----

.gravity:
    mov ax, [hero_vy]
    add ax, GRAVITY
    cmp ax, MAX_FALL
    jle .vy_ok
    mov ax, MAX_FALL
.vy_ok:
    mov [hero_vy], ax

    ; ---- 4. move horizontally, stop at walls ----

    mov ax, [hero_x]
    add ax, [hero_vx]
    mov [hero_x], ax

    cmp word [hero_vx], 0
    je .move_y
    jl .wall_left

    add ax, HB_RIGHT            ; leading edge on the right
    push ax
    call HeroWallAt
    jnc .move_y
    and ax, 0FFF0h              ; left edge of the wall tile
    sub ax, HB_RIGHT + 1
    mov [hero_x], ax
    mov word [hero_vx], 0
    jmp .move_y

.wall_left:
    add ax, HB_LEFT             ; leading edge on the left
    push ax
    call HeroWallAt
    jnc .move_y
    and ax, 0FFF0h
    add ax, TILE_SIZE - HB_LEFT ; just right of the wall tile
    mov [hero_x], ax
    mov word [hero_vx], 0

    ; ---- 5. move vertically, land or bump the head ----

.move_y:
    mov byte [hero_ground], 0
    mov ax, [hero_y]
    add ax, [hero_vy]
    mov [hero_y], ax

    cmp word [hero_vy], 0
    jl .going_up

    add ax, [hero_h]
    dec ax                      ; AX = y of the feet
    mov dx, [hero_x]
    add dx, HB_LEFT
    push dx
    push ax
    call IsSolidAt
    jc .land
    add dx, HB_RIGHT - HB_LEFT
    push dx
    push ax
    call IsSolidAt
    jnc .edges

.land:
    and ax, 0FFF0h              ; top of the tile under the feet
    sub ax, [hero_h]
    mov [hero_y], ax
    mov word [hero_vy], 0
    mov byte [hero_ground], 1
    jmp .edges

.going_up:
    mov dx, [hero_x]            ; centre of the head first
    add dx, HB_MID
    push dx
    push ax
    call IsSolidAt
    jnc .head_corners

    mov bx, dx                  ; HitBlock(col, row)
    shr bx, 4
    push bx
    mov bx, ax
    shr bx, 4
    push bx
    call HitBlock
    jmp .bump

.head_corners:
    mov dx, [hero_x]
    add dx, HB_LEFT
    push dx
    push ax
    call IsSolidAt
    jc .bump
    add dx, HB_RIGHT - HB_LEFT
    push dx
    push ax
    call IsSolidAt
    jnc .edges

.bump:
    and ax, 0FFF0h              ; just below the block
    add ax, TILE_SIZE
    mov [hero_y], ax
    mov word [hero_vy], 0

    ; ---- 6. level edges ----

.edges:
    mov ax, [camera_x]
    cmp [hero_x], ax
    jge .right_end
    mov [hero_x], ax            ; invisible wall at the camera
    mov word [hero_vx], 0

.right_end:
    cmp word [hero_x], HERO_MAX_X
    jle .pose
    mov word [hero_x], HERO_MAX_X
    mov word [hero_vx], 0

    ; ---- 7. pose ----

.pose:
    mov byte [hero_pose], 2     ; in the air: jump
    cmp byte [hero_ground], 0
    je .out
    mov byte [hero_pose], 0     ; standing
    cmp word [hero_vx], 0
    je .out
    test word [frame_count], 2  ; running: swap every 2 frames
    jz .out
    mov byte [hero_pose], 1

.out:
    pop dx
    pop bx
    pop ax
    ret


;==============================================
; Name     : HeroWallAt
; Purpose  : test one column of Mario's hitbox for a wall,
;            every HB_STEP pixels from the top, then the
;            bottom row (3 points small, 5 points big)
; Inputs   : (stack) px
; Outputs  : CF = 1 if any point is solid
; Changes  : flags only (ret 2)
;==============================================

HeroWallAt:
    push bp
    mov bp, sp
    push ax
    push dx
    push si

    xor si, si              ; SI = 0 (Mario ke sir se offset shuru kiya)
    mov dx, [hero_h]        ; Mario ki current height li (16 ya 32)
    dec dx                  ; DX = hero_h - 1 (paon ka exact pixel offset)

.point:
    mov ax, [hero_y]        ; Mario ki top Y position
    add ax, si              ; Current test point ki Y position banayi
    push word [bp+4]        ; px (left ya right edge) pass kiya
    push ax                 ; py pass kiya
    call IsSolidAt          ; Check kiya ke yahan deewar hai?
    jc .out                 ; Agar CF=1 (deewar mil gayi), toh foran bahar niklo (CF=1 hi rahega)
    add si, HB_STEP         ; Agla point 8 pixels neeche check karo
    cmp si, dx              ; Kya hum paon tak pohanch gaye?
    jb .point               ; Agar abhi upar hain, toh loop chalao

    mov ax, [hero_y]        ; Aakhri check bilkul paon (bottom row) par
    add ax, dx
    push word [bp+4]
    push ax
    call IsSolidAt          ; Iska result (CF) hi final result hoga

.out:
    pop si
    pop dx
    pop ax
    pop bp
    ret 2                   ; 1 parameter (2 bytes) stack se saaf kiya


;==============================================
; Name     : DrawHero
; Purpose  : draw Mario (small or Super) at his screen
;            position; mirrored when facing left, blinking
;            while hurt_timer runs
; Inputs   : hero_*, camera_x, hurt_timer
; Outputs  : none
; Changes  : none
;==============================================

DrawHero:
    push ax
    push bx

    mov bl, [hero_pose]
    xor bh, bh
    shl bx, 1
    cmp byte [hero_big], 0
    je .small
    mov bx, [hero_sprites_big + bx]
    jmp .have_sprite
.small:
    mov bx, [hero_sprites + bx]
.have_sprite:

    mov ax, [hero_x]
    sub ax, [camera_x]
    push ax                     ; x on screen
    push word [hero_y]          ; y
    push bx                     ; sprite
    xor ax, ax
    cmp byte [hero_face], 0
    je .no_mirror
    mov ax, FLAG_MIRROR
.no_mirror:
    cmp word [hurt_timer], 0
    je .flags
    or ax, FLAG_BLINK
.flags:
    push ax
    call DrawSprite

    pop bx
    pop ax
    ret


;==============================================
; Name     : UpdateCamera
; Purpose  : follow Mario once his screen x passes CAMERA_LEAD,
;            never scroll back, stop at CAMERA_MAX
; Inputs   : hero_x, camera_x
; Outputs  : camera_x
; Changes  : none
;==============================================

UpdateCamera:
    push ax

    mov ax, [hero_x]
    sub ax, CAMERA_LEAD         ; AX = wanted camera
    cmp ax, CAMERA_MAX
    jle .max_ok
    mov ax, CAMERA_MAX
.max_ok:
    cmp ax, [camera_x]
    jle .out                    ; never move left
    mov [camera_x], ax

.out:
    pop ax
    ret


;==============================================
; Name     : ResetHero
; Purpose  : Mario back to the start (standing on the
;            ground, small or Super as he is), camera to 0
; Inputs   : hero_big
; Outputs  : hero_*, camera_x
; Changes  : none
;==============================================

ResetHero:
    push ax

    mov ax, SMALL_H
    cmp byte [hero_big], 0
    je .size
    mov ax, BIG_H
.size:
    mov [hero_h], ax
    neg ax
    add ax, HERO_START_Y + SMALL_H  ; feet where small Mario's are
    mov [hero_y], ax

    mov word [hero_x], HERO_START_X
    mov word [hero_vx], 0
    mov word [hero_vy], 0
    mov byte [hero_face], 0
    mov byte [hero_ground], 0
    mov byte [hero_pose], 0
    mov word [hurt_timer], 0
    mov word [camera_x], 0

    pop ax
    ret


;==============================================
; Name     : GrowHero
; Purpose  : small Mario becomes Super Mario (32 tall); his
;            feet stay where they are
; Inputs   : none
; Outputs  : hero_big, hero_h, hero_y
; Changes  : none
;==============================================

GrowHero:
    cmp byte [hero_big], 0
    jne .out
    mov byte [hero_big], 1
    mov word [hero_h], BIG_H
    sub word [hero_y], BIG_H - SMALL_H
.out:
    ret


;==============================================
; Name     : ShrinkHero
; Purpose  : Super Mario was hit: back to small, blinking
;            and safe for HURT_FRAMES
; Inputs   : none
; Outputs  : hero_big, hero_h, hero_y, hurt_timer
; Changes  : none
;==============================================

ShrinkHero:
    mov byte [hero_big], 0
    mov word [hero_h], SMALL_H
    add word [hero_y], BIG_H - SMALL_H
    mov word [hurt_timer], HURT_FRAMES
    ret


;==============================================
; Name     : HurtHero
; Purpose  : an enemy hit Mario: Super Mario shrinks,
;            small Mario dies
; Inputs   : hero_big
; Outputs  : see ShrinkHero / KillHero
; Changes  : none
;==============================================

HurtHero:
    cmp byte [hero_big], 0
    je .die
    call ShrinkHero
    ret
.die:
    call KillHero
    ret
