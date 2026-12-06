;==============================================================
; enemies.asm : Goombas, Koopas, shells and the mushroom
;   ResetEnemies, UpdateEnemies, MoveWalker, FallEnemy,
;   ShellHits, SpawnMushroom, DrawEnemies, CheckHeroEnemies
; enemy_table holds MAX_ENEMIES records of ENEMY_SIZE bytes;
; fields are read with [bx + E_...]. The mushroom power-up
; uses a free record too (type EN_MUSHROOM).
;
; Walking things (Goomba, Koopa, mushroom, kicked shell) all
; move by E_VX pixels per frame in direction E_DIR and turn
; around at walls.
;==============================================================


;==============================================
; Name     : ResetEnemies
; Purpose  : copy this level's starting records over
;            enemy_table (REP MOVSW)
; Inputs   : cur_level
; Outputs  : enemy_table
; Changes  : none
;==============================================

ResetEnemies:
    push bx
    push cx
    push si
    push di
    push es

    push ds
    pop es
    mov bx, [cur_level]
    shl bx, 1
    mov si, [level_enemies + bx]
    mov di, enemy_table
    mov cx, MAX_ENEMIES * ENEMY_SIZE / 2
    cld
    rep movsw

    pop es
    pop di
    pop si
    pop cx
    pop bx
    ret


;==============================================
; Name     : UpdateEnemies
; Purpose  : one frame for every record:
;            waiting   -> walking when near the screen
;            walking   -> MoveWalker + FallEnemy
;            shell     -> FallEnemy (stands still)
;            moving shell -> MoveWalker + FallEnemy + ShellHits
;            rising mushroom -> up 1 pixel, then walking
;            flat      -> removed after FLAT_FRAMES
;            anything below the screen or far from the camera
;            is removed
; Inputs   : enemy_table, camera_x
; Outputs  : enemy_table
; Changes  : none
;==============================================

UpdateEnemies:
    push ax
    push bx
    push cx

    mov bx, enemy_table
    mov cx, MAX_ENEMIES

.loop:
    cmp word [bx + E_TYPE], EN_NONE
    je .next

    mov ax, [bx + E_STATE]
    cmp ax, ES_WAITING      ; Screen par aane ka intezar kar raha hai
    je .waiting
    cmp ax, ES_WALKING      ; Chal raha hai
    je .walking
    cmp ax, ES_SHELL        ; Ruka shell
    je .shell
    cmp ax, ES_SHELL_MOVE   ; Phisalta shell
    je .shell_move
    cmp ax, ES_RISING       ; Block se nikalta mushroom
    je .rising
    cmp ax, ES_FLAT         ; Pichka hua Goomba
    jne .next

    dec word [bx + E_TIMER] ; Flat timer kam karo
    jnz .next
    jmp .remove             ; Timer 0 toh gayab karo

.waiting:
    mov ax, [camera_x]
    add ax, ENEMY_WAKE_X    ; Camera + 336 pixels ke andar aaya?
    cmp [bx + E_X], ax
    jge .next               ; Abhi door hai toh soya rahe
    mov word [bx + E_STATE], ES_WALKING ; Jaag gaya, chalna shuru!
    jmp .next

.rising:
    dec word [bx + E_Y]     ; Har frame 1 pixel upar utho
    dec word [bx + E_TIMER] ; 16 frames tak uthega
    jnz .next
    mov word [bx + E_STATE], ES_WALKING ; Poora nikal aaya, ab chalega
    jmp .next

.shell_move:
    cmp word [bx + E_TIMER], 0 ; Grace timer kam karo
    je .no_grace
    dec word [bx + E_TIMER]
.no_grace:
    call MoveWalker         ; Aage badho
    call FallEnemy          ; Gravity lagao
    call ShellHits          ; Raaste mein aane wale enemies ko urao
    jmp .check_out

.walking:
    call MoveWalker         ; Chalo
.shell:
    call FallEnemy          ; Zameen par raho / gaddhe mein giro

.check_out:
    cmp word [bx + E_Y], PIT_Y ; Gaddhe mein gir gaya?
    jge .remove
    mov ax, [camera_x]
    sub ax, ENEMY_BEHIND    ; Camera se 32px peeche reh gaya?
    cmp [bx + E_X], ax
    jl .remove
    add ax, ENEMY_BEHIND + SCREEN_WIDTH + ENEMY_AHEAD ; Camera se bohat aage nikal gaya?
    cmp [bx + E_X], ax
    jg .remove
    jmp .next

.remove:
    mov word [bx + E_STATE], ES_REMOVED ; Slot free kar diya

.next:
    add bx, ENEMY_SIZE
    dec cx
    jnz .loop

    pop cx
    pop bx
    pop ax
    ret[cite: 2]


;==============================================
; Name     : MoveWalker
; Purpose  : move one record E_VX pixels in E_DIR; turn
;            around if the tile ahead (mid height) is solid
; Inputs   : BX -> record
; Outputs  : E_X, E_DIR
; Changes  : none
;==============================================
MoveWalker:
    push ax
    push dx

    mov ax, [bx + E_X]
    cmp word [bx + E_DIR], 0 ; 0 = Right, 1 = Left
    jne .go_left
    add ax, [bx + E_VX]     ; Right ki taraf speed add ki
    mov dx, ax
    add dx, TILE_SIZE - 1   ; Right kinara check hoga
    jmp .test_wall
.go_left:
    sub ax, [bx + E_VX]     ; Left ki taraf speed minus ki
    mov dx, ax              ; Left kinara check hoga

.test_wall:
    push dx                 ; Test X
    mov dx, [bx + E_Y]
    add dx, TILE_SIZE / 2   ; Enemy ki kamar (middle Y) par deewar check ki
    push dx
    call IsSolidAt
    jnc .step               ; Deewar nahi hai toh kadam badhao
    xor word [bx + E_DIR], 1 ; Deewar hai! 0 ko 1 aur 1 ko 0 kar do (palat jao)
    jmp .out
.step:
    mov [bx + E_X], ax      ; Nayi X position save ki

.out:
    pop dx
    pop ax
    ret

FallEnemy:
    push ax
    push dx

    mov ax, [bx + E_VY]
    add ax, GRAVITY         ; Gravity +1
    cmp ax, MAX_FALL        ; Terminal velocity (10) se zyada na ho
    jle .vy_ok
    mov ax, MAX_FALL
.vy_ok:
    mov [bx + E_VY], ax
    add [bx + E_Y], ax      ; Neeche giraya

    mov dx, [bx + E_Y]
    add dx, TILE_SIZE - 1   ; Paon ki Y position
    mov ax, [bx + E_X]
    add ax, HB_LEFT         ; Left paon check
    push ax
    push dx
    call IsSolidAt
    jc .land
    add ax, HB_RIGHT - HB_LEFT ; Right paon check
    push ax
    push dx
    call IsSolidAt
    jnc .out                ; Dono paon hawa mein hain toh girte raho

.land:
    and dx, 0FFF0h          ; Tile ke top edge par snap kiya (multiple of 16)
    sub dx, TILE_SIZE       ; Enemy ki height minus ki
    mov [bx + E_Y], dx      ; Zameen par bitha diya
    mov word [bx + E_VY], 0 ; Girne ki speed 0

.out:
    pop dx
    pop ax
    ret[cite: 2]

;==============================================
; Name     : ShellHits
; Purpose  : a sliding shell knocks out every Goomba or Koopa
;            it touches (+PTS_SHELL_KILL each)
; Inputs   : BX -> the sliding shell
; Outputs  : enemy_table, score
; Changes  : none
;==============================================

ShellHits:
    push ax
    push cx
    push si

    mov si, enemy_table     ; SI se poori table scan hogi (BX khud shell hai)
    mov cx, MAX_ENEMIES

.loop:
    cmp si, bx              ; Khud apne aap se takrao check nahi karna
    je .next
    cmp word [si + E_TYPE], EN_GOOMBA
    je .type_ok
    cmp word [si + E_TYPE], EN_KOOPA
    jne .next               ; Mushroom ko nahi marna
.type_ok:
    mov ax, [si + E_STATE]
    cmp ax, ES_WALKING
    je .state_ok
    cmp ax, ES_SHELL
    je .state_ok
    cmp ax, ES_SHELL_MOVE
    jne .next
.state_ok:
    mov ax, [si + E_X]      ; X ka fasla check kiya (|dx| < 16)
    sub ax, [bx + E_X]
    cmp ax, -(TILE_SIZE - 1)
    jl .next
    cmp ax, TILE_SIZE - 1
    jg .next
    mov ax, [si + E_Y]      ; Y ka fasla check kiya (|dy| < 16)
    sub ax, [bx + E_Y]
    cmp ax, -(TILE_SIZE - 1)
    jl .next
    cmp ax, TILE_SIZE - 1
    jg .next

    mov word [si + E_STATE], ES_REMOVED ; Doosra enemy khatam!
    push word PTS_SHELL_KILL ; +200 score
    call AddScore

.next:
    add si, ENEMY_SIZE
    dec cx
    jnz .loop

    pop si
    pop cx
    pop ax
    ret[cite: 2]


;==============================================
; Name     : SpawnMushroom
; Purpose  : put a mushroom in a free record, inside the
;            block it comes out of (it rises, then walks right)
; Inputs   : (stack, pushed in this order) col, row
; Outputs  : CF = 0 spawned, CF = 1 no free record
; Changes  : flags only (ret 4)
;==============================================

SpawnMushroom:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx

    mov bx, enemy_table
    mov cx, MAX_ENEMIES
.find:
    cmp word [bx + E_TYPE], EN_NONE
    je .found
    cmp word [bx + E_STATE], ES_REMOVED
    je .found
    add bx, ENEMY_SIZE
    loop .find
    stc                         ; table full
    jmp .out

.found:
    mov word [bx + E_TYPE], EN_MUSHROOM
    mov word [bx + E_STATE], ES_RISING
    mov ax, [bp+6]
    shl ax, 4
    mov [bx + E_X], ax          ; x = col * 16
    mov ax, [bp+4]
    shl ax, 4
    mov [bx + E_Y], ax          ; y = row * 16 (inside the block)
    mov word [bx + E_VX], MUSHROOM_SPEED
    mov word [bx + E_DIR], 0    ; walks right
    mov word [bx + E_TIMER], MUSH_RISE
    mov word [bx + E_VY], 0
    clc

.out:
    pop cx
    pop bx
    pop ax
    pop bp
    ret 4


;==============================================
; Name     : DrawEnemies
; Purpose  : draw every visible record:
;            Goomba (flips every 8 frames) or flat Goomba,
;            Koopa (faces its direction), shell, mushroom.
;            Drawn before the map, so a rising mushroom is
;            hidden behind its block.
; Inputs   : enemy_table, camera_x, frame_count
; Outputs  : none
; Changes  : none
;==============================================

DrawEnemies:
    push ax
    push bx
    push cx
    push dx
    push si

    mov bx, enemy_table
    mov cx, MAX_ENEMIES

.loop:
    mov ax, [bx + E_STATE]
    cmp ax, ES_WAITING
    je .next
    cmp ax, ES_REMOVED
    je .next
    xor dx, dx                  ; DX = flags

    mov si, spr_mushroom
    cmp word [bx + E_TYPE], EN_MUSHROOM
    je .on_screen

    cmp word [bx + E_TYPE], EN_KOOPA
    jne .goomba
    mov si, spr_shell
    cmp ax, ES_WALKING
    jne .on_screen
    mov si, spr_koopa           ; art faces right
    cmp word [bx + E_DIR], 0
    je .on_screen
    mov dx, FLAG_MIRROR
    jmp .on_screen

.goomba:
    cmp word [bx + E_TYPE], EN_GOOMBA
    jne .next
    mov si, spr_goomba_flat
    cmp ax, ES_FLAT
    je .on_screen
    mov si, spr_goomba
    test word [frame_count], 8
    jz .on_screen
    mov dx, FLAG_MIRROR

.on_screen:
    mov ax, [bx + E_X]
    sub ax, [camera_x]          ; AX = screen x
    cmp ax, -TILE_SIZE
    jle .next
    cmp ax, SCREEN_WIDTH
    jge .next

    push ax
    push word [bx + E_Y]
    push si
    push dx
    call DrawSprite

.next:
    add bx, ENEMY_SIZE
    dec cx
    jnz .loop

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


;==============================================
; Name     : CheckHeroEnemies
; Purpose  : Mario against every active record.
;            Mushroom: Mario grows (+1000).
;            Stomp = overlap while falling with the feet above
;            the enemy's middle last frame.
;              Goomba : stomp -> flat (+100), else hurt
;              Koopa  : stomp -> shell (+100), else hurt
;              shell  : touch or stomp -> kicked away (+100)
;              sliding shell: stomp -> stops (+100), else hurt
;            While Mario blinks (hurt_timer) enemies are
;            ignored.
; Inputs   : hero_*, enemy_table
; Outputs  : enemy_table, hero_vy, score; may call HurtHero
; Changes  : none
;==============================================

CheckHeroEnemies:
    push ax
    push bx
    push cx
    push dx

    mov bx, enemy_table     ; BX ko enemies array ke pehle record par rakha
    mov cx, MAX_ENEMIES     ; Loop 8 dafa chalega

.loop:
    cmp word [bx + E_TYPE], EN_NONE ; Kya ye slot khali hai?
    je .next                ; Khali hai toh agle enemy par jao
    mov ax, [bx + E_STATE]  ; Enemy ki state check karo
    cmp ax, ES_WALKING      ; Chal raha hai?
    je .active
    cmp ax, ES_SHELL        ; Ruka hua shell hai?
    je .active
    cmp ax, ES_SHELL_MOVE   ; Phisalta hua shell hai?
    jne .next               ; Agar waiting/flat/rising hai toh collision nahi hoga

.active:
    ; -- AABB Rectangle Overlap Check (4 sides check hoti hain) --
    mov ax, [hero_x]
    add ax, HB_LEFT         ; Mario ka left edge
    mov dx, [bx + E_X]
    add dx, TILE_SIZE - 1   ; Enemy ka right edge
    cmp ax, dx
    jg .next                ; Mario enemy ke bilkul right par hai -> No collision

    mov ax, [bx + E_X]      ; Enemy ka left edge
    mov dx, [hero_x]
    add dx, HB_RIGHT        ; Mario ka right edge
    cmp ax, dx
    jg .next                ; Mario enemy ke bilkul left par hai -> No collision

    mov ax, [hero_y]        ; Mario ka top
    mov dx, [bx + E_Y]
    add dx, TILE_SIZE - 1   ; Enemy ka bottom
    cmp ax, dx
    jg .next                ; Mario enemy se neeche hai -> No collision

    mov ax, [bx + E_Y]      ; Enemy ka top
    mov dx, [hero_y]
    add dx, [hero_h]
    dec dx                  ; Mario ka bottom (paon)
    cmp ax, dx
    jg .next                ; Mario enemy se upar hai -> No collision

    ; -- Agar yahan pohanche toh takrao (Collision) ho chuka hai! --
    cmp word [bx + E_TYPE], EN_MUSHROOM ; Kya ye mushroom hai?
    jne .enemy              ; Nahi, dushman hai
    mov word [bx + E_STATE], ES_REMOVED ; Mushroom gayab karo
    call GrowHero           ; Mario ko Super Mario banao
    push word PTS_MUSHROOM  ; +1000 points do
    call AddScore
    jmp .next

.enemy:
    cmp word [hurt_timer], 0 ; Kya Mario abhi blink kar raha hai (invincible)?
    jne .next               ; Haan toh ignore karo

    ; -- STOMP TEST (Kya Mario ne upar se chhalang maar kar kuchla?) --
    xor al, al              ; AL = 0 (farz kiya ke stomp nahi hai)
    mov dx, [hero_vy]       ; Mario ki vertical speed
    cmp dx, 0
    jle .have_stomp         ; Agar upar ja raha hai ya ruka hai (<=0), toh stomp nahi ho sakta
    neg dx                  ; -hero_vy kiya
    add dx, [hero_y]
    add dx, [hero_h]        ; DX = pichli frame mein Mario ke paon kahan thay
    push ax
    mov ax, [bx + E_Y]
    add ax, TILE_SIZE / 2   ; Enemy ka darmiyani hissa (middle Y)
    cmp dx, ax              ; Pichli frame ke paon vs Enemy ka center
    pop ax
    jg .have_stomp          ; Agar paon center se neeche thay toh side collision hai
    mov al, 1               ; AL = 1 -> Confirm Stomp!
.have_stomp:

    mov dx, [bx + E_STATE]
    cmp dx, ES_SHELL        ; Kya ye ruka hua Koopa shell hai?
    je .kick                ; Shell ko chhoone ya stomp karne par kick lagti hai
    test al, al             ; Kya AL == 1 (Stomp) hai?
    jz .hurt                ; Agar 0 hai toh Mario ko damage hoga

    ; -- STOMP ACTION --
    mov word [hero_vy], STOMP_BOUNCE ; Mario thora upar uchhle ga (-6)
    push word PTS_STOMP     ; +100 points
    call AddScore
    cmp word [bx + E_TYPE], EN_GOOMBA ; Goomba hai?
    jne .to_shell           ; Nahi toh Koopa hai
    mov word [bx + E_STATE], ES_FLAT ; Goomba pichak gaya
    mov word [bx + E_TIMER], FLAT_FRAMES ; 15 frames tak pichka dikhega
    jmp .next
.to_shell:                  ; Koopa ya chalta shell -> ruka hua shell ban gaya
    mov word [bx + E_STATE], ES_SHELL
    mov word [bx + E_VX], 0
    jmp .next

.kick:
    test al, al
    jz .kick_dir
    mov word [hero_vy], STOMP_BOUNCE ; Upar se kooda toh bounce bhi milega
.kick_dir:
    mov ax, [hero_x]        ; Mario kis taraf khara hai?
    cmp ax, [bx + E_X]
    mov word [bx + E_DIR], 0 ; Left par hai toh shell Right (0) ko jayega
    jl .kicked
    mov word [bx + E_DIR], 1 ; Right par hai toh shell Left (1) ko jayega
.kicked:
    mov word [bx + E_STATE], ES_SHELL_MOVE ; Shell phisalna shuru
    mov word [bx + E_VX], SHELL_SPEED      ; Speed = 6
    mov word [bx + E_TIMER], KICK_GRACE    ; 6 frames tak Mario ko hurt nahi karega
    push word PTS_KICK      ; +100 points
    call AddScore
    jmp .next

.hurt:
    cmp dx, ES_SHELL_MOVE   ; Agar abhi abhi kick mara hai toh grace timer check karo
    jne .do_hurt
    cmp word [bx + E_TIMER], 0
    jne .next               ; Grace period chal raha hai, hurt na karo
.do_hurt:
    call HurtHero           ; Super Mario ko chota karo, ya Small Mario ko maar do
    cmp byte [game_state], ST_PLAYING ; Kya Mario mar gaya?
    jne .out                ; Agar mar gaya toh loop wahin rok do

.next:
    add bx, ENEMY_SIZE      ; Agle 16-byte record par jao
    dec cx
    jnz .loop

.out:
    pop dx
    pop cx
    pop bx
    pop ax
    ret[cite: 2]