;==============================================================
; map.asm : level map
;   GetTile, IsSolidAt, SetTile, ResetMap, DrawTile, DrawMap
; The map is level_work: MAP_ROWS rows of MAP_COLS tile codes,
; index = row * MAP_COLS + col. The original maps (level.inc)
; are never changed.
;==============================================================


;==============================================
; Name     : GetTile
; Purpose  : tile code at a world pixel position
; Inputs   : (stack, pushed in this order) px, py (signed)
; Outputs  : AL = tile code
;            px < 0 or px >= LEVEL_PIXELS -> TILE_GROUND (wall)
;            py < 0 or py >= PIT_Y         -> TILE_SKY
; Changes  : AX (result), procedure removes 2 params (ret 4)
;==============================================

GetTile:
    push bp
    mov bp, sp
    push bx
    push dx

    mov ax, [bp+6]              ; AX = px
    cmp ax, LEVEL_PIXELS        ; unsigned: a negative px is huge too
    jae .solid

    mov dx, [bp+4]              ; DX = py
    cmp dx, PIT_Y               ; unsigned: a negative py is huge too
    jae .sky

    shr ax, 4                   ; AX = column
    mov bx, ax
    mov ax, dx
    shr ax, 4                   ; AX = row
    mov dx, MAP_COLS
    mul dx                      ; AX = row * MAP_COLS
    add bx, ax                  ; BX = index
    mov al, [level_work + bx]
    jmp .out

.solid:
    mov al, TILE_GROUND
    jmp .out

.sky:
    mov al, TILE_SKY

.out:
    pop dx
    pop bx
    pop bp
    ret 4


;==============================================
; Name     : IsSolidAt
; Purpose  : is the tile at a world pixel position solid?
;            (codes TILE_GROUND .. TILE_STAIR)
; Inputs   : (stack, pushed in this order) px, py
; Outputs  : CF = 1 solid, CF = 0 not solid
; Changes  : flags only (ret 4)
;==============================================

IsSolidAt:
    push bp
    mov bp, sp
    push ax

    push word [bp+6]            ; px
    push word [bp+4]            ; py
    call GetTile

    cmp al, TILE_GROUND
    jb .not_solid
    cmp al, TILE_STAIR
    ja .not_solid

    pop ax
    pop bp
    stc
    ret 4

.not_solid:
    pop ax
    pop bp
    clc
    ret 4


;==============================================
; Name     : SetTile
; Purpose  : change one tile of the working map
; Inputs   : (stack, pushed in this order) col, row, code
; Outputs  : none
; Changes  : none (ret 6)
;==============================================

SetTile:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx

    mov ax, [bp+6]              ; AX = row
    mov bx, MAP_COLS
    mul bx                      ; AX = row * MAP_COLS
    add ax, [bp+8]              ; + col
    mov bx, ax
    mov al, [bp+4]              ; AL = code
    mov [level_work + bx], al

    pop dx
    pop bx
    pop ax
    pop bp
    ret 6


;==============================================
; Name     : ResetMap
; Purpose  : copy the current level's original map over
;            level_work (REP MOVSW)
; Inputs   : cur_level, level_maps
; Outputs  : none
; Changes  : none
;==============================================

ResetMap:
    push bx
    push cx
    push si
    push di
    push es

    push ds
    pop es
    mov bx, [cur_level]
    shl bx, 1
    mov si, [level_maps + bx]
    mov di, level_work
    mov cx, MAP_SIZE / 2
    cld
    rep movsw

    pop es
    pop di
    pop si
    pop cx
    pop bx
    ret


;==============================================
; Name     : DrawTile
; Purpose  : fast copy of an opaque 16x16 tile into the frame
;            buffer, one REP MOVSW per row (no clipping, so the
;            whole tile must be on screen)
; Inputs   : (stack, pushed in this order) x, y, address
; Outputs  : none
; Changes  : none (ret 6)
;==============================================

DrawTile:
    push bp
    mov bp, sp
    push ax
    push cx
    push dx
    push si
    push di
    push es

    mov ax, [frame_seg]
    mov es, ax

    mov di, [bp+6]              ; DI = y * 320 + x
    mov ax, di
    shl di, 8
    shl ax, 6
    add di, ax
    add di, [bp+8]

    mov si, [bp+4]
    add si, 2                   ; skip width and height bytes

    mov dx, TILE_SIZE           ; rows left
    cld

.row:
    mov cx, TILE_SIZE / 2
    rep movsw
    add di, SCREEN_WIDTH - TILE_SIZE
    dec dx
    jnz .row

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop ax
    pop bp
    ret 6


;==============================================
; Name     : DrawMap
; Purpose  : draw the visible part of the map (21 columns,
;            rows 1..11) into the frame buffer, scrolled by
;            camera_x. Sky is skipped (the frame is already
;            cleared to sky). Fully visible opaque tiles use
;            DrawTile; edge columns and coins use DrawSprite.
; Inputs   : none (camera_x, level_work)
; Outputs  : none
; Changes  : none
;==============================================

DrawMap:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov ax, [camera_x]
    mov bx, ax
    shr bx, 4                   ; BX = first visible column
    mov dx, bx
    shl dx, 4
    sub dx, ax                  ; DX = screen x of that column (0..-15)

    mov cx, VISIBLE_COLS

.col_loop:
    cmp bx, MAP_COLS
    jae .done

    lea si, [bx + MAP_COLS]     ; SI = index of (row 1, this column)
    mov di, TILE_SIZE           ; DI = screen y of row 1

.row_loop:
    mov al, [level_work + si]
    test al, al
    jz .next_row                ; sky: nothing to draw

    push bx
    xor ah, ah
    mov bx, ax
    shl bx, 1
    mov ax, [tile_sprites + bx] ; AX = sprite address
    pop bx

    cmp byte [level_work + si], TILE_COIN
    je .slow                    ; coin has transparent pixels
    cmp dx, 0
    jl .slow                    ; partly off the left edge
    cmp dx, SCREEN_WIDTH - TILE_SIZE
    jg .slow                    ; partly off the right edge

    push dx                     ; x
    push di                     ; y
    push ax                     ; address
    call DrawTile
    jmp .next_row

.slow:
    push dx                     ; x
    push di                     ; y
    push ax                     ; address
    push word 0                 ; flags
    call DrawSprite

.next_row:
    add si, MAP_COLS
    add di, TILE_SIZE
    cmp di, MAP_ROWS * TILE_SIZE
    jb .row_loop

    inc bx
    add dx, TILE_SIZE
    dec cx
    jnz .col_loop

.done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
