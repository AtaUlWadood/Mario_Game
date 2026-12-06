;==============================================================
; game.asm : rules, game states and the main loop
;   HitBlock, GotCoin, TryCoinAt, CollectCoins, CheckPitAndFlag,
;   KillHero, DyingStep, WinStep, SetSky, ResetLevel, NewGame,
;   DrawWorld, DrawMessage, state handlers, GameLoop,
;   ExitProgram
;==============================================================

str_clear   db 'COURSE CLEAR!', 0
str_won     db 'YOU SAVED THE DAY!', 0
str_over    db 'GAME OVER', 0
str_paused  db 'PAUSED', 0
str_enter   db 'PRESS ENTER', 0
str_press_p db 'PRESS P TO PLAY', 0
str_thanks  db 'THANK YOU FOR PLAYING', 0
str_title   db 'SUPER MARIO', 0
str_sub     db 'IN 8086 ASSEMBLY', 0
str_start   db 'START GAME', 0
str_exit    db 'EXIT', 0
str_arrow   db '>', 0
str_help1   db 'ARROWS MOVE  SHIFT RUN', 0
str_help2   db 'SPACE JUMP  P PAUSE  ESC MENU', 0

; One handler per state number (index = game_state * 2)
state_table:
    dw StateTitle               ; ST_TITLE     menu
    dw StatePlaying             ; ST_PLAYING
    dw StateDying               ; ST_DYING
    dw StateLifeLost            ; ST_LIFELOST  level intro / lives
    dw StateWin                 ; ST_WIN
    dw StateLevelDone           ; ST_LEVELDONE
    dw StateGameOver            ; ST_GAMEOVER


;==============================================
; Name     : HitBlock
; Purpose  : Mario's head hit a solid tile.
;            coin ? block     -> empty block, +1 coin
;            mushroom ? block -> empty block, mushroom rises
;            brick and Super Mario -> brick breaks (+50)
; Inputs   : (stack, pushed in this order) col, row
; Outputs  : level_work, coins, score, enemy_table
; Changes  : none (ret 4)
;==============================================

HitBlock:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx

    mov ax, [bp+4]              ; index = row * 60 + col
    mov bx, MAP_COLS
    mul bx
    add ax, [bp+6]
    mov bx, ax

    mov al, [level_work + bx]
    cmp al, TILE_QCOIN
    je .coin
    cmp al, TILE_QMUSH
    je .mushroom
    cmp al, TILE_BRICK
    jne .out
    cmp byte [hero_big], 0
    je .out                     ; small Mario only bumps bricks

    push word [bp+6]            ; Super Mario breaks the brick
    push word [bp+4]
    push word TILE_SKY
    call SetTile
    push word PTS_BRICK
    call AddScore
    jmp .out

.mushroom:
    push word [bp+6]
    push word [bp+4]
    push word TILE_EMPTY
    call SetTile
    push word [bp+6]
    push word [bp+4]
    call SpawnMushroom
    jnc .out
    call GotCoin                ; no free record: a coin instead
    jmp .out

.coin:
    push word [bp+6]
    push word [bp+4]
    push word TILE_EMPTY
    call SetTile
    call GotCoin

.out:
    pop dx
    pop bx
    pop ax
    pop bp
    ret 4


;==============================================
; Name     : GotCoin
; Purpose  : coins + 1 and PTS_COIN points.
;            Every COINS_PER_LIFE coins: coins back to 0
;            and one extra life (up to MAX_LIVES).
; Inputs   : none
; Outputs  : coins, lives, score
; Changes  : none
;==============================================

GotCoin:
    inc word [coins]
    cmp word [coins], COINS_PER_LIFE
    jb .score
    mov word [coins], 0
    cmp word [lives], MAX_LIVES
    jae .score
    inc word [lives]            ; 1-UP
.score:
    push word PTS_COIN
    call AddScore
    ret


;==============================================
; Name     : TryCoinAt
; Purpose  : if the tile at a world pixel is a coin,
;            collect it (tile becomes sky)
; Inputs   : (stack, pushed in this order) px, py
; Outputs  : level_work, coins, score
; Changes  : none (ret 4)
;==============================================

TryCoinAt:
    push bp
    mov bp, sp
    push ax

    push word [bp+6]
    push word [bp+4]
    call GetTile
    cmp al, TILE_COIN
    jne .out

    mov ax, [bp+6]
    shr ax, 4
    push ax                     ; col
    mov ax, [bp+4]
    shr ax, 4
    push ax                     ; row
    push word TILE_SKY
    call SetTile
    call GotCoin

.out:
    pop ax
    pop bp
    ret 4


;==============================================
; Name     : CollectCoins
; Purpose  : collect coins along the left and right edges
;            of Mario's hitbox (every HB_STEP pixels and the
;            bottom row, so Super Mario's middle counts too)
; Inputs   : hero_x, hero_y, hero_h
; Outputs  : level_work, coins, score
; Changes  : none
;==============================================

CollectCoins:
    push ax
    push bx
    push dx
    push si

    mov bx, [hero_h]
    dec bx                      ; BX = offset of the bottom row
    xor si, si                  ; SI = offset from the top

.point:
    mov dx, [hero_y]
    add dx, si
    mov ax, [hero_x]
    add ax, HB_LEFT
    push ax
    push dx
    call TryCoinAt
    add ax, HB_RIGHT - HB_LEFT
    push ax
    push dx
    call TryCoinAt

    cmp si, bx
    je .done
    add si, HB_STEP
    cmp si, bx
    jb .point
    mov si, bx                  ; last pass: the bottom row
    jmp .point

.done:
    pop si
    pop dx
    pop bx
    pop ax
    ret


;==============================================
; Name     : CheckPitAndFlag
; Purpose  : fell into a pit -> KillHero.
;            Touched the flag pole (top, middle or bottom of
;            the hitbox's right edge) -> points by the height
;            of the feet, snap to the pole, state ST_WIN.
; Inputs   : hero_x, hero_y, hero_h
; Outputs  : game_state, score, hero_*
; Changes  : none
;==============================================

CheckPitAndFlag:
    push ax
    push bx
    push dx

    cmp word [hero_y], PIT_Y ; Kya Mario gaddhe mein gir gaya?
    jl .flag                ; Nahi, abhi upar hai -> flag check karo
    call KillHero           ; Gaddhe mein gaya -> maut!
    jmp .out

.flag:
    mov bx, [hero_x]
    add bx, HB_RIGHT        ; Mario ka right edge

    mov dx, [hero_y]        ; 1. Sir ke paas flag check
    push bx
    push dx
    call GetTile
    cmp al, TILE_FLAG
    je .won
    mov ax, [hero_h]        ; 2. Darmiyan (waist) ke paas flag check
    shr ax, 1
    add dx, ax
    push bx
    push dx
    call GetTile
    cmp al, TILE_FLAG
    je .won
    mov dx, [hero_y]        ; 3. Paon ke paas flag check
    add dx, [hero_h]
    dec dx
    push bx
    push dx
    call GetTile
    cmp al, TILE_FLAG
    jne .out                ; Flag nahi mila

.won:
    mov ax, [hero_y]        ; Paon kis tile row par hain?
    add ax, [hero_h]
    dec ax
    sar ax, 4               ; Row = feet_y / 16
    mov dx, 5000            ; Sabse upar (row <= 3): 5000 points
    cmp ax, 3
    jle .give
    mov dx, 2000            ; Row 4: 2000 points
    cmp ax, 4
    je .give
    mov dx, 800             ; Row 5: 800 points
    cmp ax, 5
    je .give
    mov dx, 400             ; Row 6-7: 400 points
    cmp ax, 7
    jle .give
    mov dx, 100             ; Sabse neeche: 100 points
.give:
    push dx
    call AddScore

    and bx, 0FFF0h          ; Pole ke bilkul saath Mario ko chipka diya
    sub bx, TILE_SIZE / 2
    mov [hero_x], bx
    mov word [hero_vx], 0
    mov word [hero_vy], 0
    mov byte [hero_face], 0 ; Right munh karke
    mov byte [hero_pose], 2 ; Pole pakarne wala jump pose
    mov byte [game_state], ST_WIN ; Jeetne ki state shuru!

.out:
    pop dx
    pop bx
    pop ax
    ret[cite: 2]

;==============================================
; Name     : KillHero
; Purpose  : start the death animation. An enemy death hops
;            up first; a pit death only falls.
; Inputs   : hero_y
; Outputs  : game_state = ST_DYING, death_timer, hero speed
; Changes  : none
;==============================================

KillHero:
    mov byte [game_state], ST_DYING     ; State = mar raha hai
    mov word [death_timer], DEATH_FRAMES ; 30 frames ka timer
    mov word [hero_vx], 0
    mov word [hurt_timer], 0
    mov byte [hero_pose], 2
    mov word [hero_vy], 0
    cmp word [hero_y], PIT_Y            ; Agar gaddhe mein gira hai toh jump nahi marega
    jge .out
    mov word [hero_vy], DEATH_HOP       ; Enemy se mara toh -8 speed se uchhle ga
.out:
    ret

DyingStep:
    push ax

    mov ax, [hero_vy]
    add ax, GRAVITY         ; Gravity lagti rahegi (deewaron se guzar kar neeche girega)
    cmp ax, MAX_FALL
    jle .vy_ok
    mov ax, MAX_FALL
.vy_ok:
    mov [hero_vy], ax
    add [hero_y], ax

    dec word [death_timer]  ; Timer kam karo
    jnz .out                ; Jab tak 0 na ho, girte raho

    mov byte [hero_big], 0  ; Super Mario power khatam
    dec word [lives]        ; Ek jaan kam hui
    cmp word [lives], 0     ; Kya saari lives khatam?
    je .game_over
    call EnterLevelIntro    ; Lives bachi hain toh "WORLD 1-n" screen dikhao
    jmp .out
.game_over:
    mov byte [game_state], ST_GAMEOVER ; Game Over screen par jao
    call ClearKeyHits       ; Purani dabayi hui keys saaf karo

.out:
    pop ax
    ret

WinStep:
    push ax

    mov ax, BASE_TOP_Y      ; Pole ke neeche wale block ki top Y (144)
    sub ax, [hero_h]        ; Mario ke khare hone ki Y position
    cmp [hero_y], ax        ; Kya neeche pohanch gaya?
    jge .landed
    add word [hero_y], WIN_SLIDE ; 2 pixels neeche phislo
    cmp [hero_y], ax
    jle .out
    mov [hero_y], ax        ; Agar zyada neeche chala gaya toh exact base par roko
    jmp .out

.landed:
    mov byte [hero_pose], 0 ; Khare hone wala pose
    mov byte [game_state], ST_LEVELDONE ; Course Clear screen par jao
    call ClearKeyHits

.out:
    pop ax
    ret[cite: 2]

;==============================================
; Name     : WinStep
; Purpose  : slide Mario down the pole until he stands on
;            the base block, then ST_LEVELDONE
; Inputs   : hero_y, hero_h
; Outputs  : hero_y, game_state
; Changes  : none
;==============================================

WinStep:
    push ax

    mov ax, BASE_TOP_Y
    sub ax, [hero_h]            ; AX = y standing on the base
    cmp [hero_y], ax
    jge .landed
    add word [hero_y], WIN_SLIDE
    cmp [hero_y], ax
    jle .out
    mov [hero_y], ax
    jmp .out

.landed:
    mov byte [hero_pose], 0
    mov byte [game_state], ST_LEVELDONE
    call ClearKeyHits

.out:
    pop ax
    ret


;==============================================
; Name     : SetSky
; Purpose  : set the sky colour (palette slot COL_SKY) for
;            the current level
; Inputs   : cur_level, level_skies
; Outputs  : VGA palette slot COL_SKY
; Changes  : none
;==============================================

SetSky:
    push ax
    push bx
    push cx
    push dx
    push si

    mov bx, [cur_level]         ; SI = level_skies + level * 3
    mov si, bx
    shl si, 1
    add si, bx
    add si, level_skies

    mov dx, 3C8h                ; DAC write index
    mov al, COL_SKY
    out dx, al
    inc dx                      ; DAC data
    mov cx, 3
    cld
    rep outsb                   ; red, green, blue

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


;==============================================
; Name     : ResetLevel
; Purpose  : map, enemies, Mario, camera and sky of the
;            current level back to the start (score, coins,
;            lives and Super Mario are kept)
; Inputs   : cur_level
; Outputs  : none
; Changes  : none
;==============================================

ResetLevel:
    call ClearKeyHits
    call ResetMap
    call ResetEnemies
    call ResetHero
    call SetSky
    mov byte [paused], 0
    ret


;==============================================
; Name     : NewGame
; Purpose  : level 1, small Mario, score, coins and lives
;            reset, then the level intro screen
; Inputs   : none
; Outputs  : none
; Changes  : none
;==============================================

NewGame:
    mov word [cur_level], 0
    mov byte [hero_big], 0
%ifdef TEST_BIG
    mov byte [hero_big], 1      ; test builds only (nasm -DTEST_BIG)
%endif
    mov word [score], 0
    mov word [score+2], 0
    mov word [coins], 0
    mov word [lives], START_LIVES
%ifdef TEST_LEVEL
    mov word [cur_level], TEST_LEVEL    ; test builds only
%endif
%ifdef TEST_COINS
    mov word [coins], TEST_COINS        ; test builds only
%endif
    call EnterLevelIntro
    ret


;==============================================
; Name     : EnterLevelIntro
; Purpose  : reset the current level and show the
;            "WORLD 1-n / lives" screen for INTRO_FRAMES
;            (state ST_LIFELOST), then play
; Inputs   : cur_level
; Outputs  : game_state, screen_timer
; Changes  : none
;==============================================

EnterLevelIntro:
    call ResetLevel
    mov word [screen_timer], INTRO_FRAMES
    mov byte [game_state], ST_LIFELOST
    ret


;==============================================
; Name     : EnterTitle
; Purpose  : go to the title screen: level 1 map and sky as
;            the background, START GAME selected
; Inputs   : none
; Outputs  : game_state = ST_TITLE
; Changes  : none
;==============================================

EnterTitle:
    mov word [cur_level], 0
    call ResetMap
    call SetSky
    mov word [camera_x], 0
    mov byte [title_sel], 0
    mov byte [paused], 0
    call ClearKeyHits
    mov byte [game_state], ST_TITLE
    ret


;==============================================
; Name     : DrawWorld
; Purpose  : the whole picture of one frame: sky, enemies,
;            tiles, Mario, HUD. Enemies go before the tiles so
;            a rising mushroom is hidden by its block.
; Inputs   : none
; Outputs  : none
; Changes  : none
;==============================================

DrawWorld:
    push word COL_SKY
    call ClearFrame
    call DrawEnemies
    call DrawMap
    call DrawHero
    call DrawHUD
    ret


;==============================================
; Name     : DrawMessage
; Purpose  : dark box in the middle of the screen with a
;            yellow title line and a white second line
;            (used for the pause box)
; Inputs   : (stack, pushed in this order) title, line 2
; Outputs  : none
; Changes  : none (ret 4)
;==============================================

MSG_X       equ 64
MSG_Y       equ 72
MSG_W       equ 192
MSG_H       equ 44

DrawMessage:
    push bp
    mov bp, sp

    push word MSG_X
    push word MSG_Y
    push word MSG_W
    push word MSG_H
    push word COL_DARK
    call FillRect

    push word MSG_Y + 10
    push word [bp+6]
    push word COL_YELLOW
    call DrawCentered

    push word MSG_Y + 26
    push word [bp+4]
    push word COL_WHITE
    call DrawCentered

    pop bp
    ret 4


;==============================================
; Name     : DrawPanel
; Purpose  : a framed box: gold border, dark inside
; Inputs   : (stack, pushed in this order) x, y, width, height
; Outputs  : none
; Changes  : none (ret 8)
;==============================================

DrawPanel:
    push bp
    mov bp, sp
    push ax

    push word [bp+10]           ; border
    push word [bp+8]
    push word [bp+6]
    push word [bp+4]
    push word COL_GOLD
    call FillRect

    mov ax, [bp+10]             ; inside, PANEL_BORDER smaller
    add ax, PANEL_BORDER
    push ax
    mov ax, [bp+8]
    add ax, PANEL_BORDER
    push ax
    mov ax, [bp+6]
    sub ax, PANEL_BORDER * 2
    push ax
    mov ax, [bp+4]
    sub ax, PANEL_BORDER * 2
    push ax
    push word COL_DARK
    call FillRect

    pop ax
    pop bp
    ret 8


;==============================================
; Name     : DrawScoreLine
; Purpose  : "SCORE 000000" centred on one line
; Inputs   : (stack) y
; Outputs  : none
; Changes  : none (ret 2)
;==============================================

DrawScoreLine:
    push bp
    mov bp, sp

    push word SCORE_LINE_X
    push word [bp+4]
    push word str_score
    push word COL_WHITE
    call DrawText

    push word SCORE_LINE_X + 6 * FONT_WIDTH
    push word [bp+4]
    push word COL_WHITE
    call DrawScore

    pop bp
    ret 2


;==============================================
; Name     : DrawTitle
; Purpose  : title screen: level 1 as the background, a
;            framed panel with the game name, the menu
;            (selected line yellow with an arrow) and help
; Inputs   : (stack) selection (0 = START GAME, 1 = EXIT)
; Outputs  : none
; Changes  : none (ret 2)
;==============================================

DrawTitle:
    push bp
    mov bp, sp
    push ax
    push bx

    push word COL_SKY
    call ClearFrame
    call DrawMap
    DRAWSPR HERO_START_X, HERO_START_Y, spr_mario_stand, 0

    push word TITLE_PANEL_X
    push word TITLE_PANEL_Y
    push word TITLE_PANEL_W
    push word TITLE_PANEL_H
    call DrawPanel

    push word TITLE_NAME_Y
    push word str_title
    push word COL_RED
    call DrawBigCentered

    push word TITLE_SUB_Y
    push word str_sub
    push word COL_GOLD
    call DrawCentered

    ; menu: the selected line is yellow with an arrow

    mov ax, COL_WHITE           ; AX = colour of START GAME
    mov bx, COL_WHITE           ; BX = colour of EXIT
    cmp word [bp+4], 0
    jne .exit_sel
    mov ax, COL_YELLOW
    push word MENU_ARROW_X
    push word MENU_START_Y
    jmp .arrow
.exit_sel:
    mov bx, COL_YELLOW
    push word MENU_ARROW_X
    push word MENU_EXIT_Y
.arrow:
    push word str_arrow
    push word COL_YELLOW
    call DrawText

    push word MENU_TEXT_X
    push word MENU_START_Y
    push word str_start
    push ax
    call DrawText

    push word MENU_TEXT_X
    push word MENU_EXIT_Y
    push word str_exit
    push bx
    call DrawText

    push word HELP1_Y           ; controls under the panel
    push word str_help1
    push word COL_WHITE
    call DrawCentered
    push word HELP2_Y
    push word str_help2
    push word COL_WHITE
    call DrawCentered

    pop bx
    pop ax
    pop bp
    ret 2


;==============================================
; Name     : DrawLifeLost
; Purpose  : black screen with the HUD, "WORLD 1-n", a Mario
;            icon and the lives left (shown before every try)
; Inputs   : cur_level, lives
; Outputs  : none
; Changes  : none
;==============================================

DrawLifeLost:
    push ax

    push word COL_BLACK
    call ClearFrame
    call DrawHUD

    push word INTRO_WORLD_X
    push word INTRO_WORLD_Y
    push word str_world
    push word COL_WHITE
    call DrawText
    mov ax, [cur_level]
    add ax, '1'
    push word INTRO_WORLD_X + 8 * FONT_WIDTH
    push word INTRO_WORLD_Y
    push ax
    push word COL_WHITE
    call DrawChar

    DRAWSPR INTRO_MARIO_X, INTRO_MARIO_Y, spr_mario_stand, 0

    push word INTRO_LIVES_X
    push word INTRO_MARIO_Y + 4
    push word str_times
    push word COL_WHITE
    call DrawText
    push word INTRO_LIVES_X + 2 * FONT_WIDTH
    push word INTRO_MARIO_Y + 4
    push word [lives]
    push word 2
    push word COL_WHITE
    call DrawNumber

    pop ax
    ret


;==============================================
; Name     : DrawLevelComplete
; Purpose  : framed screen after the flag: COURSE CLEAR (or
;            the ending after the last level), the score
;            and PRESS ENTER
; Inputs   : cur_level, score
; Outputs  : none
; Changes  : none
;==============================================

DrawLevelComplete:
    push ax

    push word COL_BLACK
    call ClearFrame
    call DrawHUD
    push word SCREEN_PANEL_X
    push word SCREEN_PANEL_Y
    push word SCREEN_PANEL_W
    push word SCREEN_PANEL_H
    call DrawPanel

    mov ax, [cur_level]
    inc ax
    cmp ax, LEVEL_COUNT
    jb .more_levels

    push word SCREEN_LINE1_Y    ; after the last level
    push word str_won
    push word COL_YELLOW
    call DrawCentered
    push word SCREEN_LINE2_Y
    push word str_thanks
    push word COL_WHITE
    call DrawCentered
    jmp .score

.more_levels:
    push word SCREEN_LINE1_Y
    push word str_clear
    push word COL_YELLOW
    call DrawBigCentered

.score:
    push word SCREEN_SCORE_Y
    call DrawScoreLine
    push word SCREEN_ENTER_Y
    push word str_enter
    push word COL_WHITE
    call DrawCentered

    pop ax
    ret


;==============================================
; Name     : DrawGameOver
; Purpose  : framed GAME OVER screen with the final score
;            and PRESS ENTER
; Inputs   : score
; Outputs  : none
; Changes  : none
;==============================================

DrawGameOver:
    push word COL_BLACK
    call ClearFrame
    call DrawHUD
    push word SCREEN_PANEL_X
    push word SCREEN_PANEL_Y
    push word SCREEN_PANEL_W
    push word SCREEN_PANEL_H
    call DrawPanel

    push word SCREEN_LINE1_Y
    push word str_over
    push word COL_RED
    call DrawBigCentered

    push word SCREEN_SCORE_Y
    call DrawScoreLine
    push word SCREEN_ENTER_Y
    push word str_enter
    push word COL_WHITE
    call DrawCentered
    ret


;==============================================
; State handlers: one frame each, called by GameLoop
;==============================================

StateTitle:                     ; Up/Down choose, Enter selects
    push word KEY_UP
    call TakeKeyHit
    jnc .no_up
    mov byte [title_sel], 0
.no_up:
    push word KEY_DOWN
    call TakeKeyHit
    jnc .no_down
    mov byte [title_sel], 1
.no_down:
    push word KEY_ENTER
    call TakeKeyHit
    jnc .draw
    cmp byte [title_sel], 0
    jne .exit
    call NewGame                ; START GAME: goes to the intro
    call DrawLifeLost
    ret
.exit:
    mov byte [game_state], ST_EXIT
    ret

.draw:
    push ax
    mov al, [title_sel]
    xor ah, ah
    push ax
    call DrawTitle
    pop ax
    ret

StatePlaying:
    push word KEY_P             ; P pauses and un-pauses
    call TakeKeyHit
    jnc .no_toggle
    xor byte [paused], 1
.no_toggle:
    cmp byte [paused], 0
    je .run
    call DrawWorld              ; paused: picture only
    push word str_paused
    push word str_press_p
    call DrawMessage
    ret

.run:
    call UpdateHero
    call UpdateEnemies
    call CheckHeroEnemies
    cmp byte [game_state], ST_PLAYING
    jne .draw
    call CollectCoins
    call CheckPitAndFlag
    call UpdateCamera
.draw:
    call DrawWorld
    ret

StateDying:
    call DyingStep
    cmp byte [game_state], ST_DYING
    jne .changed
    call DrawWorld
    ret
.changed:                       ; intro or game over starts now
    cmp byte [game_state], ST_LIFELOST
    jne .over
    call DrawLifeLost
    ret
.over:
    call DrawGameOver
    ret

StateLifeLost:                  ; level intro: wait, then play
    call DrawLifeLost
    dec word [screen_timer]
    jnz .out
    mov byte [game_state], ST_PLAYING
.out:
    ret

StateWin:
    call WinStep
    call DrawWorld
    ret

StateLevelDone:
    push ax
    call DrawLevelComplete
    push word KEY_ENTER
    call TakeKeyHit
    jnc .out

    mov ax, [cur_level]
    inc ax
    cmp ax, LEVEL_COUNT
    jb .next_level
    call EnterTitle             ; last level done: back to the title
    jmp .out

.next_level:
    mov [cur_level], ax         ; next level, keep everything else
    call EnterLevelIntro

.out:
    pop ax
    ret

StateGameOver:
    call DrawGameOver
    push word KEY_ENTER
    call TakeKeyHit
    jnc .out
    call EnterTitle
.out:
    ret


;==============================================
; Name     : GameLoop
; Purpose  : the main loop. Every timer tick: call the
;            handler of game_state through state_table,
;            show the frame, count it. Esc goes back to the
;            title; Esc on the title quits.
; Inputs   : game_state
; Outputs  : none (returns when game_state = ST_EXIT)
; Changes  : none
;==============================================

GameLoop:
    push bx

.frame:
    call WaitTick

    push word KEY_ESC
    call TakeKeyHit
    jnc .run
    cmp byte [game_state], ST_TITLE
    je .quit
    call EnterTitle             ; Esc in the game: back to the title
    jmp .run
.quit:
    mov byte [game_state], ST_EXIT
    jmp .out

.run:
    mov bl, [game_state]
    xor bh, bh
    shl bx, 1
    call [state_table + bx]

    call PresentFrame
    inc word [frame_count]

    cmp byte [game_state], ST_EXIT
    jne .frame

.out:
    pop bx
    ret


;==============================================
; Name     : ExitProgram
; Purpose  : restore the keyboard and timer, text mode, and
;            exit to DOS. Every exit path goes through here.
; Inputs   : none
; Outputs  : does not return
;==============================================

ExitProgram:
    call RemoveInput
    call RestoreTextMode
    mov ax, 4C00h
    int 21h
