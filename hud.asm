;==============================================================
; hud.asm : text, numbers, score and the HUD
;   GetFont, DrawChar, DrawText, DrawCentered, DrawNumber,
;   DrawScore, AddScore, DrawHUD
; Text uses the 8x8 font in the video BIOS ROM (INT 10h 1130h),
; drawn into our frame buffer like everything else.
;==============================================================

font_off    dw 0                ; far pointer to the BIOS 8x8 font
font_seg    dw 0

str_score   db 'SCORE', 0
str_times   db 'x', 0
str_world   db 'WORLD 1-', 0       ; level digit is drawn after it


;==============================================
; Name     : GetFont
; Purpose  : get the address of the BIOS 8x8 font
;            (INT 10h AX=1130h, BH=03h -> ES:BP)
; Inputs   : none
; Outputs  : font_off, font_seg
; Changes  : none
;==============================================

GetFont:
    push ax
    push bx
    push cx
    push dx
    push bp
    push es

    mov ax, 1130h
    mov bh, 03h                 ; 8x8 font, characters 0..127
    int 10h
    mov [font_off], bp
    mov [font_seg], es

    pop es
    pop bp
    pop dx
    pop cx
    pop bx
    pop ax
    ret


;==============================================
; Name     : DrawChar
; Purpose  : draw one 8x8 character (only its set pixels)
;            into the frame buffer. No clipping: the whole
;            character must be on screen.
; Inputs   : (stack, pushed in this order) x, y, char, colour
; Outputs  : none
; Changes  : none (ret 8)
;==============================================

DrawChar:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es

    mov ax, [frame_seg]
    mov es, ax

    mov di, [bp+8]              ; DI = y * 320 + x
    mov ax, di
    shl di, 8
    shl ax, 6
    add di, ax
    add di, [bp+10]

    mov bl, [bp+4]              ; BL = colour
    mov si, [bp+6]
    and si, 007Fh
    shl si, 3                   ; 8 bytes per character
    add si, [font_off]
    mov ds, [font_seg]          ; DS:SI -> glyph (no DS data below)

    mov dx, FONT_HEIGHT
    cld

.row:
    lodsb                       ; AL = 8 pixels, bit 7 = left
    mov ah, al
    mov cx, FONT_WIDTH
    push di
.pixel:
    shl ah, 1
    jnc .skip
    mov [es:di], bl
.skip:
    inc di
    loop .pixel
    pop di
    add di, SCREEN_WIDTH
    dec dx
    jnz .row

    pop es
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 8


;==============================================
; Name     : DrawText
; Purpose  : draw a zero-terminated string
; Inputs   : (stack, pushed in this order)
;            x, y, address, colour
; Outputs  : none
; Changes  : none (ret 8)
;==============================================

DrawText:
    push bp
    mov bp, sp
    push ax
    push bx
    push si

    mov bx, [bp+10]             ; BX = x
    mov si, [bp+6]              ; SI -> text

.next:
    mov al, [si]
    test al, al
    jz .done
    xor ah, ah
    push bx                     ; x
    push word [bp+8]            ; y
    push ax                     ; char
    push word [bp+4]            ; colour
    call DrawChar
    add bx, FONT_WIDTH
    inc si
    jmp .next

.done:
    pop si
    pop bx
    pop ax
    pop bp
    ret 8


;==============================================
; Name     : DrawCentered
; Purpose  : draw a zero-terminated string centred on screen
; Inputs   : (stack, pushed in this order) y, address, colour
; Outputs  : none
; Changes  : none (ret 6)
;==============================================

DrawCentered:
    push bp
    mov bp, sp
    push ax
    push si

    mov si, [bp+6]              ; count the characters
    xor ax, ax
.count:
    cmp byte [si], 0
    je .counted
    inc ax
    inc si
    jmp .count

.counted:
    shl ax, 2                   ; half the width = len * 4
    neg ax
    add ax, SCREEN_WIDTH / 2    ; x = 160 - len * 4

    push ax
    push word [bp+8]
    push word [bp+6]
    push word [bp+4]
    call DrawText

    pop si
    pop ax
    pop bp
    ret 6


;==============================================
; Name     : DrawCharBig
; Purpose  : draw one character at double size (16x16):
;            every font pixel becomes a 2x2 block.
;            No clipping: it must be fully on screen.
; Inputs   : (stack, pushed in this order) x, y, char, colour
; Outputs  : none
; Changes  : none (ret 8)
;==============================================

DrawCharBig:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es

    mov ax, [frame_seg]
    mov es, ax

    mov di, [bp+8]              ; DI = y * 320 + x
    mov ax, di
    shl di, 8
    shl ax, 6
    add di, ax
    add di, [bp+10]

    mov bl, [bp+4]              ; BL = colour
    mov si, [bp+6]
    and si, 007Fh
    shl si, 3
    add si, [font_off]
    mov ds, [font_seg]          ; DS:SI -> glyph (no DS data below)

    mov dx, FONT_HEIGHT
    cld

.row:
    lodsb
    mov ah, al
    mov cx, FONT_WIDTH
    push di
.pixel:
    shl ah, 1
    jnc .skip
    mov [es:di], bl                     ; 2x2 block
    mov [es:di + 1], bl
    mov [es:di + SCREEN_WIDTH], bl
    mov [es:di + SCREEN_WIDTH + 1], bl
.skip:
    add di, 2
    loop .pixel
    pop di
    add di, SCREEN_WIDTH * 2
    dec dx
    jnz .row

    pop es
    pop ds
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 8


;==============================================
; Name     : DrawBigCentered
; Purpose  : draw a zero-terminated string at double size,
;            centred on the screen
; Inputs   : (stack, pushed in this order) y, address, colour
; Outputs  : none
; Changes  : none (ret 6)
;==============================================

DrawBigCentered:
    push bp
    mov bp, sp
    push ax
    push bx
    push si

    mov si, [bp+6]              ; count the characters
    xor bx, bx
.count:
    cmp byte [si], 0
    je .counted
    inc bx
    inc si
    jmp .count

.counted:
    shl bx, 3                   ; half the width = len * 8
    neg bx
    add bx, SCREEN_WIDTH / 2    ; BX = x of the first character

    mov si, [bp+6]
.next:
    mov al, [si]
    test al, al
    jz .done
    xor ah, ah
    push bx
    push word [bp+8]
    push ax
    push word [bp+4]
    call DrawCharBig
    add bx, FONT_WIDTH * 2
    inc si
    jmp .next

.done:
    pop si
    pop bx
    pop ax
    pop bp
    ret 6


;==============================================
; Name     : DrawNumber
; Purpose  : draw a 16-bit number with leading zeros.
;            Repeated division by 10, remainders pushed on the
;            stack and popped in reverse order.
; Inputs   : (stack, pushed in this order)
;            x, y, value, digits, colour
; Outputs  : none
; Changes  : none (ret 10)
;==============================================

DrawNumber:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx

    mov ax, [bp+8]              ; AX = value
    mov cx, [bp+6]              ; CX = digits
    mov bx, 10

.divide:
    xor dx, dx
    div bx                      ; AX = AX / 10, DX = digit
    push dx
    loop .divide

    mov cx, [bp+6]
    mov bx, [bp+12]             ; BX = x

.print:
    pop ax
    add al, '0'
    push bx
    push word [bp+10]
    push ax
    push word [bp+4]
    call DrawChar
    add bx, FONT_WIDTH
    loop .print

    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 10


;==============================================
; Name     : DrawScore
; Purpose  : draw the 32-bit score as 6 digits. Each digit
;            divides DX:AX by 10 in two steps (high word,
;            then low word with the high remainder).
; Inputs   : (stack, pushed in this order) x, y, colour
; Outputs  : none
; Changes  : none (ret 6)
;==============================================

DrawScore:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov si, [score+2]           ; SI = high word
    mov di, [score]             ; DI = low word
    mov bx, 10
    mov cx, 6

.divide:
    xor dx, dx
    mov ax, si
    div bx                      ; high / 10, DX = remainder
    mov si, ax
    mov ax, di
    div bx                      ; (rem:low) / 10, DX = digit
    mov di, ax
    push dx
    loop .divide

    mov cx, 6
    mov bx, [bp+8]              ; BX = x

.print:
    pop ax
    add al, '0'
    push bx
    push word [bp+6]
    push ax
    push word [bp+4]
    call DrawChar
    add bx, FONT_WIDTH
    loop .print

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 6


;==============================================
; Name     : AddScore
; Purpose  : add points to the 32-bit score (ADD then ADC),
;            clamped to 999999
; Inputs   : (stack) points
; Outputs  : score
; Changes  : none (ret 2)
;==============================================

AddScore:
    push bp
    mov bp, sp
    push ax

    mov ax, [bp+4]
    add [score], ax
    adc word [score+2], 0

    cmp word [score+2], SCORE_MAX_HI
    jb .ok
    ja .clamp
    cmp word [score], SCORE_MAX_LO
    jbe .ok

.clamp:
    mov word [score+2], SCORE_MAX_HI
    mov word [score], SCORE_MAX_LO

.ok:
    pop ax
    pop bp
    ret 2


;==============================================
; Name     : DrawHUD
; Purpose  : black strip on tile row 0 with SCORE, coins,
;            WORLD 1-n and the lives: one heart per life
;            up to 3, or a heart and 'x' and the number when
;            there are more (after a 1-UP)
; Inputs   : score, coins, lives, cur_level
; Outputs  : none
; Changes  : none
;==============================================

DrawHUD:
    push ax
    push bx
    push cx

    push word 0
    push word 0
    push word SCREEN_WIDTH
    push word HUD_HEIGHT
    push word COL_BLACK
    call FillRect

    push word HUD_SCORE_LBL_X
    push word HUD_TEXT_Y
    push word str_score
    push word COL_WHITE
    call DrawText

    push word HUD_SCORE_X
    push word HUD_TEXT_Y
    push word COL_WHITE
    call DrawScore

    DRAWSPR HUD_COIN_X, 0, spr_coin, 0

    push word HUD_COINS_X
    push word HUD_TEXT_Y
    push word str_times
    push word COL_WHITE
    call DrawText

    push word HUD_COINS_X + FONT_WIDTH
    push word HUD_TEXT_Y
    push word [coins]
    push word 2
    push word COL_WHITE
    call DrawNumber

    push word HUD_WORLD_X
    push word HUD_TEXT_Y
    push word str_world
    push word COL_WHITE
    call DrawText

    mov ax, [cur_level]         ; level digit: 1, 2, ...
    add ax, '1'
    push word HUD_LEVEL_X
    push word HUD_TEXT_Y
    push ax
    push word COL_WHITE
    call DrawChar

    cmp word [lives], START_LIVES
    jbe .hearts

    ; more lives than hearts: heart x number

    DRAWSPR HUD_HEART_X, HUD_HEART_Y, spr_heart_full, 0
    push word HUD_HEART_X + HUD_HEART_GAP - 2
    push word HUD_TEXT_Y
    push word str_times
    push word COL_WHITE
    call DrawText
    push word HUD_HEART_X + HUD_HEART_GAP + FONT_WIDTH - 2
    push word HUD_TEXT_Y
    push word [lives]
    push word 2
    push word COL_WHITE
    call DrawNumber
    jmp .done

    ; hearts: full for each life left, empty for the rest

.hearts:
    mov ax, HUD_HEART_X
    xor cx, cx                  ; CX = heart number 0..2
.heart:
    mov bx, spr_heart_full
    cmp cx, [lives]
    jb .draw_heart
    mov bx, spr_heart_empty
.draw_heart:
    push ax
    push word HUD_HEART_Y
    push bx
    push word 0
    call DrawSprite
    add ax, HUD_HEART_GAP
    inc cx
    cmp cx, START_LIVES
    jb .heart

.done:
    pop cx
    pop bx
    pop ax
    ret
