;==============================================================
; Project  : Super Mario Engine (EL2003 COAL Semester Project)
; Group    : (group number), Section (section)
; Members  : (names and roll numbers)
; Module   : 1 Skeleton, 2 Drawing, 5 Frame buffer, 4 Sprites,
;            core game (map, input, hero, enemies, HUD, states)
; Date     : 28-11-2026
; Tools    : NASM, DOSBox 0.74-3
;
; Files    : mario.asm   main program, data and drawing procedures
;            consts.inc  shared constants (EQU only)
;            sprites.inc sprite artwork (data only)
;            tiles.inc   tile and heart pictures, tile_sprites table
;            level.inc   level map and starting enemies
;            map.asm     GetTile, IsSolidAt, SetTile, DrawMap
;            input.asm   keyboard (INT 09h) and timer (INT 08h)
;            hero.asm    Mario movement, collision, camera
;            enemies.asm Goombas, stomp or hurt
;            hud.asm     text, numbers, score, HUD
;            game.asm    rules, game states, main loop, exit
;
; Controls : Left/Right move, Shift run, Space or Up jump,
;            Enter continue, Esc quit
; Build    : nasm -O3 src\mario.asm -i src\ -o mario.com
;==============================================================

bits 16
org 100h

jmp start                       ; skip over data and procedures

%include "consts.inc"


;==============================================================
; MACRO DRAWSPR x, y, address, flags
; Pushes the four DrawSprite parameters in order and calls it.
; Just a shortcut so scenes stay readable.
;==============================================================

%macro DRAWSPR 4
    push word %1                ; x
    push word %2                ; y
    push word %3                ; sprite address
    push word %4                ; flags
    call DrawSprite
%endmacro


; ---------------------------------------------------------
; DATA AREA
; ---------------------------------------------------------

frame_seg   dw 0                ; segment of the off-screen frame buffer
frame_count dw 0                ; frames drawn so far (used for blinking)

msg_nomem db 'Not enough memory for frame buffer.$'

; Game colours for slots 16..33, three bytes each: red, green, blue.
; Each value is 0..63 (6-bit VGA DAC). Order must match COL_ constants.

palette_data:
    db 23,37,63     ; 16 sky
    db  0,42, 0     ; 17 grass
    db 50,19, 3     ; 18 dirt / brick
    db 25, 8, 0     ; 19 brick dark
    db 50,37,20     ; 20 tan
    db 54,10, 0     ; 21 Mario red
    db 63,38,14     ; 22 skin
    db 63,47, 0     ; 23 coin yellow
    db 32,52, 4     ; 24 pipe green
    db  0,30, 0     ; 25 pipe dark
    db 38,20, 0     ; 26 Goomba brown
    db 10,20,60     ; 27 overall blue
    db 63,63,63     ; 28 white
    db  4, 3, 3     ; 29 dark outline
    db 30,14, 0     ; 30 brown (hair, shoes)
    db  0,50,10     ; 31 Koopa green
    db  0,30, 5     ; 32 Koopa dark green
    db 50,32, 0     ; 33 coin gold


%include "sprites.inc"
%include "tiles.inc"
%include "level.inc"

; ---- hero (world pixels) ----
hero_x      dw HERO_START_X
hero_y      dw HERO_START_Y     ; top of the sprite
hero_vx     dw 0                ; signed pixels per frame
hero_vy     dw 0
hero_face   db 0                ; 0 right, 1 left
hero_ground db 0                ; 1 when standing on something solid
hero_pose   db 0                ; 0 stand, 1 run, 2 jump
hero_big    db 0                ; 1 = Super Mario
hero_h      dw SMALL_H          ; height: SMALL_H or BIG_H
hurt_timer  dw 0                ; > 0: blinking, cannot be hurt

; ---- camera, score, lives ----
camera_x    dw 0
score       dd 0                ; 32-bit, ADD/ADC
coins       dw 0
lives       dw START_LIVES
death_timer dw 0

; ---- input and timing ----
key_state   times 128 db 0      ; 1 = key held, indexed by scan code
key_hit     times 128 db 0      ; 1 = pressed since the game last read it
tick_count  dw 0                ; incremented by the timer handler
last_tick   dw 0

; ---- state ----
game_state  db ST_TITLE
paused      db 0                ; 1 while P has paused the game
title_sel   db 0                ; title menu: 0 START GAME, 1 EXIT
screen_timer dw 0               ; frames left on the level intro screen
cur_level   dw 0                ; 0 = World 1-1, 1 = World 1-2

; ---- map and enemies ----
level_work  times MAP_SIZE db 0             ; working copy of level_orig
enemy_table times MAX_ENEMIES * ENEMY_SIZE db 0


;==============================================
; Name     : AllocFrameBuffer
; Purpose  : reserve 64000 bytes in a second segment
;            (shrink our block with INT 21h/4Ah, then
;            allocate with INT 21h/48h)
; Inputs   : none
; Outputs  : [frame_seg] = segment of the buffer
;            CF = 0 success, CF = 1 failure
; Changes  : flags only (all registers preserved)
;==============================================

AllocFrameBuffer:
    push ax
    push bx
    push es

    mov ax, cs
    mov es, ax
    mov bx, 1000h
    mov ah, 4Ah
    int 21h
    jc .fail

    mov bx, FRAME_PARAS
    mov ah, 48h
    int 21h
    jc .fail

    mov [frame_seg], ax
    clc
    jmp .out

.fail:
    stc

.out:
    pop es
    pop bx
    pop ax
    ret


;==============================================
; Name     : SetVideoMode
; Purpose  : switch to VGA Mode 13h (320x200, 256 colours)
; Inputs   : none
; Outputs  : none (screen is in graphics mode)
; Changes  : none (all registers preserved)
;==============================================

SetVideoMode:
    push ax
    mov ax, VIDEO_MODE_GRAPHICS
    int 10h
    pop ax
    ret


;==============================================
; Name     : RestoreTextMode
; Purpose  : switch back to 80x25 text mode (call before exit)
; Inputs   : none
; Outputs  : none (screen is in text mode)
; Changes  : none (all registers preserved)
;==============================================

RestoreTextMode:
    push ax
    mov ax, VIDEO_MODE_TEXT
    int 10h
    pop ax
    ret


;==============================================
; Name     : SetPalette
; Purpose  : load palette_data into VGA colour slots
;            PAL_FIRST .. PAL_FIRST+PAL_COUNT-1
; Inputs   : none (uses palette_data, PAL_FIRST, PAL_COUNT)
; Outputs  : none (colours are active on screen)
; Changes  : none (all registers preserved)
; Note     : call AFTER SetVideoMode (a mode change resets
;            the palette)
;==============================================

SetPalette:
    push ax
    push cx
    push dx
    push si

    mov dx, 3C8h                ; DAC write-index port
    mov al, PAL_FIRST           ; first slot to write
    out dx, al

    inc dx                      ; DX = 3C9h, DAC data port
    mov si, palette_data        ; DS:SI -> table of R,G,B bytes
    mov cx, PAL_COUNT * 3       ; 3 bytes per colour
    cld
    rep outsb                   ; stream every byte to the port

    pop si
    pop dx
    pop cx
    pop ax
    ret


;==============================================
; Name     : PutPixel
; Purpose  : draw one pixel in the frame buffer;
;            pixels outside the screen are ignored
; Inputs   : (stack, pushed in this order)
;            x, y, colour
; Outputs  : none
; Changes  : none (all registers preserved),
;            procedure removes its 3 parameters (ret 6)
;==============================================

PutPixel:
    push bp
    mov bp, sp
    push ax
    push bx
    push di
    push es

    cmp word [bp+8], SCREEN_WIDTH
    jae .done

    cmp word [bp+6], SCREEN_HEIGHT
    jae .done

    mov ax, [frame_seg]
    mov es, ax

    mov bx, [bp+6]
    mov di, bx
    shl di, 8
    shl bx, 6
    add di, bx
    add di, [bp+8]

    mov al, [bp+4]
    mov [es:di], al

.done:
    pop es
    pop di
    pop bx
    pop ax
    pop bp
    ret 6


;==============================================
; Name     : FillRect
; Purpose  : draw a filled rectangle in the frame buffer;
;            the part outside the screen is clipped
; Inputs   : (stack, pushed in this order)
;            x, y, width, height, colour
; Outputs  : none
; Changes  : none (all registers preserved),
;            procedure removes its 5 parameters (ret 10)
;==============================================

FillRect:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push di
    push es

    mov ax, [bp+12]             ; AX = x
    cmp ax, SCREEN_WIDTH
    jae .done

    mov bx, [bp+10]             ; BX = y
    cmp bx, SCREEN_HEIGHT
    jae .done

    ; clip width

    mov cx, [bp+8]              ; CX = width
    mov dx, ax
    add dx, cx
    cmp dx, SCREEN_WIDTH
    jbe .width_ok

    mov cx, SCREEN_WIDTH
    sub cx, ax

.width_ok:

    ; clip height

    mov dx, [bp+6]              ; DX = height
    mov di, bx
    add di, dx
    cmp di, SCREEN_HEIGHT
    jbe .height_ok

    mov dx, SCREEN_HEIGHT
    sub dx, bx

.height_ok:

    ; calculate starting address

    mov di, bx
    shl di, 8
    shl bx, 6
    add di, bx
    add di, ax

    mov bx, cx                  ; BX = width

    mov ax, [frame_seg]
    mov es, ax

    mov al, [bp+4]              ; AL = colour
    cld

.row_loop:
    test dx, dx
    jz .done

    mov cx, bx
    push di
    rep stosb
    pop di

    add di, SCREEN_WIDTH
    dec dx
    jmp .row_loop

.done:
    pop es
    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 10


;==============================================
; Name     : ClearFrame
; Purpose  : fill the whole frame buffer with one colour
;            (REP STOSW, 32000 words)
; Inputs   : (stack) colour
; Outputs  : none
; Changes  : none (all registers preserved),
;            procedure removes its parameter (ret 2)
;==============================================

ClearFrame:
    push bp
    mov bp, sp
    push ax
    push cx
    push di
    push es

    mov ax, [frame_seg]
    mov es, ax

    xor di, di

    mov al, [bp+4]
    mov ah, al

    mov cx, FRAME_WORDS
    cld
    rep stosw

    pop es
    pop di
    pop cx
    pop ax
    pop bp
    ret 2


;==============================================
; Name     : PresentFrame
; Purpose  : copy the frame buffer to video memory
;            (REP MOVSW, 32000 words)
; Inputs   : none
; Outputs  : none (frame is visible on screen)
; Changes  : none (all registers preserved)
;==============================================

PresentFrame:
    push ax
    push cx
    push si
    push di
    push ds
    push es

    mov ax, [frame_seg]
    mov ds, ax

    mov ax, VIDEO_SEGMENT
    mov es, ax

    xor si, si
    xor di, di

    mov cx, FRAME_WORDS
    cld
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret


;==============================================
; Name     : DrawSprite
; Purpose  : draw a sprite into the frame buffer.
;            - colour 0 is transparent (never drawn)
;            - FLAG_MIRROR flips it left-right
;            - FLAG_BLINK draws it only on even frames
;            - clips on all four screen edges, so a sprite
;              half off the screen never writes outside it
;            Sprite format: db width, height, then the pixel
;            rows (width*height colour bytes, top row first).
; Inputs   : (stack, pushed in this order)
;            x       : left edge, signed word
;            y       : top edge, signed word
;            address : offset of the sprite data
;            flags   : FLAG_MIRROR / FLAG_BLINK bits
; Outputs  : none
; Changes  : none (all registers preserved),
;            procedure removes its 4 parameters (ret 8)
;==============================================

SPR_W       equ -16             ; local: sprite width  [bp-16]
SPR_H       equ -18             ; local: sprite height [bp-18]

DrawSprite:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es
    sub sp, 4                   ; room for the two locals

    ; blink: skip drawing on odd frames

    test word [bp+4], FLAG_BLINK
    jz .visible
    test word [frame_count], 1
    jnz .done

.visible:
    mov si, [bp+6]              ; SI -> sprite header
    xor ax, ax
    mov al, [si]                ; AL = width
    mov [bp+SPR_W], ax
    mov al, [si+1]              ; AL = height
    mov [bp+SPR_H], ax
    add si, 2                   ; SI -> first pixel row

    mov ax, [frame_seg]
    mov es, ax

    xor dx, dx                  ; DX = row counter

.row_loop:
    cmp dx, [bp+SPR_H]
    jae .done

    mov bx, [bp+8]              ; BX = y
    add bx, dx                  ; BX = screen y of this row
    cmp bx, SCREEN_HEIGHT       ; unsigned: also rejects negative y
    jae .next_row

    mov di, bx                  ; DI = screen y * 320
    shl di, 8
    shl bx, 6
    add di, bx

    xor cx, cx                  ; CX = column counter

.col_loop:
    cmp cx, [bp+SPR_W]
    jae .next_row

    mov bx, cx                  ; BX = source column
    test word [bp+4], FLAG_MIRROR
    jz .read_pixel
    mov bx, [bp+SPR_W]          ; mirrored: source column =
    dec bx                      ;   width - 1 - column
    sub bx, cx

.read_pixel:
    mov al, [bx+si]             ; AL = pixel of this row
    test al, al
    jz .next_pixel              ; colour 0 = transparent

    mov bx, [bp+10]             ; BX = x
    add bx, cx                  ; BX = screen x of this pixel
    cmp bx, SCREEN_WIDTH        ; unsigned: also rejects negative x
    jae .next_pixel

    mov [es:bx+di], al          ; write pixel

.next_pixel:
    inc cx
    jmp .col_loop

.next_row:
    add si, [bp+SPR_W]          ; SI -> next source row
    inc dx
    jmp .row_loop

.done:
    lea sp, [bp-14]             ; drop the locals
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 8


; ---------------------------------------------------------
; GAME MODULES (all before start:)
; ---------------------------------------------------------

%include "map.asm"
%include "input.asm"
%include "hero.asm"
%include "enemies.asm"
%include "hud.asm"
%include "game.asm"


; ---------------------------------------------------------
; MAIN PROGRAM
; ---------------------------------------------------------

start:

    ; allocate frame buffer before graphics mode

    call AllocFrameBuffer
    jc .no_memory

    call GetFont                ; BIOS 8x8 font for the HUD text
    call SetVideoMode
    call SetPalette             ; must come after the mode switch
    call InstallInput           ; our keyboard and timer handlers

    call EnterTitle             ; start on the title screen
    call GameLoop               ; returns when game_state = ST_EXIT
    call ExitProgram            ; restores everything, never returns


; ---------------------------------------------------------
; MEMORY ERROR
; ---------------------------------------------------------

.no_memory:

    mov dx, msg_nomem
    mov ah, 09h
    int 21h

    mov ax, 4C01h
    int 21h