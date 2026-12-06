;==============================================================
; input.asm : our own keyboard (INT 09h) and timer (INT 08h)
;             handlers
;   InstallInput, RemoveInput, WaitTick, KeyboardISR, TimerISR
; key_state[scan code] = 1 while a key is held.
; key_hit[scan code]   = 1 after a new press, until the game
;                        reads and clears it (so a short tap
;                        between two frames is not lost).
; tick_count goes up about 18.2 times per second.
;==============================================================

old_int9    dd 0                ; saved keyboard vector (offset, segment)
old_int8    dd 0                ; saved timer vector
input_on    db 0                ; 1 while our handlers are installed
kb_prefix   db 0                ; 1 after an E0h prefix byte


;==============================================
; Name     : KeyboardISR
; Purpose  : INT 09h handler: read the scan code from port
;            60h and update key_state (1 press, 0 release).
;            E0h prefixes are skipped; the fake shift codes
;            some keyboards send after E0h are ignored.
; Inputs   : port 60h
; Outputs  : key_state
; Changes  : none (all registers preserved)
;==============================================

KeyboardISR:
    push ax
    push bx
    push ds

    push cs
    pop ds                      ; DS = our segment

    in al, 60h                  ; AL = scan code
    cmp al, 0E0h
    jne .not_prefix
    mov byte [kb_prefix], 1
    jmp .eoi

.not_prefix:
    mov bl, al
    and bx, 007Fh               ; BX = key number (bit 7 removed)
    cmp byte [kb_prefix], 0
    mov byte [kb_prefix], 0     ; (MOV keeps the flags)
    je .store
    cmp bl, KEY_SHIFT           ; E0h + shift = fake shift, ignore
    je .eoi
    cmp bl, KEY_RSHIFT
    je .eoi

.store:
    test al, 80h
    jnz .release
    cmp byte [key_state + bx], 0    ; new press (not auto-repeat)?
    jne .held
    mov byte [key_hit + bx], 1      ; remember it until read
.held:
    mov byte [key_state + bx], 1
    jmp .eoi

.release:
    mov byte [key_state + bx], 0

.eoi:
    mov al, 20h                 ; end of interrupt to the PIC
    out 20h, al

    pop ds
    pop bx
    pop ax
    iret


;==============================================
; Name     : TimerISR
; Purpose  : INT 08h handler: count a tick, then chain to the
;            original handler (it keeps the DOS clock and
;            sends the end of interrupt)
; Inputs   : none
; Outputs  : tick_count + 1
; Changes  : none
;==============================================

TimerISR:
    inc word [cs:tick_count]
    pushf                       ; old handler ends with IRET
    call far [cs:old_int8]
    iret


;==============================================
; Name     : InstallInput
; Purpose  : save the INT 09h and INT 08h vectors and point
;            them at our handlers (INT 21h 35h / 25h)
; Inputs   : none
; Outputs  : none
; Changes  : none
;==============================================

InstallInput:
    push ax
    push bx
    push dx
    push es

    mov ax, 3509h               ; get keyboard vector -> ES:BX
    int 21h
    mov [old_int9], bx
    mov [old_int9+2], es

    mov ax, 3508h               ; get timer vector
    int 21h
    mov [old_int8], bx
    mov [old_int8+2], es

    mov dx, KeyboardISR         ; DS:DX = new handler
    mov ax, 2509h
    int 21h

    mov dx, TimerISR
    mov ax, 2508h
    int 21h

    mov byte [input_on], 1

    pop es
    pop dx
    pop bx
    pop ax
    ret


;==============================================
; Name     : RemoveInput
; Purpose  : put the original INT 09h and INT 08h vectors back
;            (safe to call more than once)
; Inputs   : none
; Outputs  : none
; Changes  : none
;==============================================

RemoveInput:
    push ax
    push dx

    cmp byte [input_on], 0
    je .out
    mov byte [input_on], 0

    push ds
    mov dx, [old_int9]
    mov ds, [old_int9+2]        ; DS:DX = old keyboard handler
    mov ax, 2509h
    int 21h
    pop ds

    push ds
    mov dx, [old_int8]
    mov ds, [old_int8+2]        ; DS:DX = old timer handler
    mov ax, 2508h
    int 21h
    pop ds

.out:
    pop dx
    pop ax
    ret


;==============================================
; Name     : ClearKeyHits
; Purpose  : forget all key presses not read yet
;            (used when the game changes screen)
; Inputs   : none
; Outputs  : key_hit all 0
; Changes  : none
;==============================================

ClearKeyHits:
    push ax
    push cx
    push di
    push es

    push ds
    pop es
    mov di, key_hit
    mov cx, 128 / 2
    xor ax, ax
    cld
    rep stosw

    pop es
    pop di
    pop cx
    pop ax
    ret


;==============================================
; Name     : TakeKeyHit
; Purpose  : read and clear the "new press" flag of one key
; Inputs   : (stack) scan code
; Outputs  : CF = 1 if the key was pressed since the last read
; Changes  : flags only (ret 2)
;==============================================

TakeKeyHit:
    push bp
    mov bp, sp
    push bx

    mov bx, [bp+4]
    cmp byte [key_hit + bx], 0
    je .none
    mov byte [key_hit + bx], 0
    pop bx
    pop bp
    stc
    ret 2

.none:
    pop bx
    pop bp
    clc
    ret 2


;==============================================
; Name     : WaitTick
; Purpose  : wait until the timer has ticked since the last
;            call (the game speed comes from the timer, not a
;            delay loop). HLT sleeps until the next interrupt.
; Inputs   : none
; Outputs  : last_tick = tick_count
; Changes  : none
;==============================================

WaitTick:
    push ax

.wait:
    mov ax, [tick_count]
    cmp ax, [last_tick]
    jne .ticked
    sti
    hlt                         ; sleep until an interrupt
    jmp .wait

.ticked:
    mov [last_tick], ax

    pop ax
    ret
