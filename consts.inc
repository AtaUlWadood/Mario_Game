;==============================================================
; consts.inc : shared constants for the whole team
; Rule       : constants only (EQU), no code and no data bytes
;==============================================================

; ---------- Screen and video ----------
SCREEN_WIDTH        equ 320
SCREEN_HEIGHT       equ 200

VIDEO_SEGMENT       equ 0A000h

VIDEO_MODE_GRAPHICS equ 0013h
VIDEO_MODE_TEXT     equ 0003h

FRAME_PARAS         equ 0FA0h   ; 64000 bytes / 16 = 4000 paragraphs
FRAME_WORDS         equ 32000   ; 64000 bytes / 2

; ---------- Tiles ----------
TILE_SIZE           equ 16
HUD_HEIGHT          equ 16

; ---------- Palette ----------
PAL_FIRST           equ 16      ; first colour slot we redefine
PAL_COUNT           equ 18      ; number of colours in palette_data

COL_BLACK           equ 0       ; slot 0 stays black = transparent for sprites
COL_SKY             equ 16
COL_GRASS           equ 17
COL_DIRT            equ 18
COL_BRICKD          equ 19
COL_TAN             equ 20
COL_RED             equ 21
COL_SKIN            equ 22
COL_YELLOW          equ 23
COL_PIPE            equ 24
COL_PIPED           equ 25
COL_GOOMBA          equ 26
COL_BLUE            equ 27
COL_WHITE           equ 28
COL_DARK            equ 29      ; near-black (real black is transparent)
COL_BROWN           equ 30      ; Mario hair and shoes
COL_GREEN           equ 31      ; Koopa shell
COL_GREEND          equ 32      ; Koopa shell dark
COL_GOLD            equ 33      ; coin outline

; ---------- DrawSprite flags ----------
FLAG_MIRROR         equ 1       ; bit 0: flip left-right (facing left)
FLAG_BLINK          equ 2       ; bit 1: draw only on even frames

; ---------- Scan codes (Appendix A.3) ----------
KEY_LEFT            equ 4Bh
KEY_RIGHT           equ 4Dh
KEY_UP              equ 48h
KEY_DOWN            equ 50h
KEY_SPACE           equ 39h
KEY_SHIFT           equ 2Ah     ; left shift
KEY_RSHIFT          equ 36h     ; right shift
KEY_P               equ 19h
KEY_ENTER           equ 1Ch
KEY_ESC             equ 01h

; ---------- Game limits (Appendix A.4) ----------
START_LIVES         equ 3
MAX_LIVES           equ 99
LEVEL_TIME          equ 300
MAX_ENEMIES         equ 8

; ---------- Level (section 7) ----------
MAP_COLS            equ 60
MAP_ROWS            equ 12
MAP_SIZE            equ 720     ; 60 * 12
LEVEL_PIXELS        equ 960     ; 60 * 16
CAMERA_MAX          equ 640     ; LEVEL_PIXELS - SCREEN_WIDTH
CAMERA_LEAD         equ 160     ; camera follows once Mario passes this screen x
%ifndef HERO_START_X                ; can be set with -D for testing
HERO_START_X        equ 32
%endif
%ifndef HERO_START_Y
HERO_START_Y        equ 144
%endif
HERO_MAX_X          equ 944     ; right end of the level
PIT_Y               equ 192     ; below this y Mario is in a pit
VISIBLE_COLS        equ 21      ; tile columns drawn per frame

; ---------- Tile codes ----------
TILE_SKY            equ 0
TILE_GROUND         equ 1
TILE_BRICK          equ 2
TILE_QCOIN          equ 3
TILE_QMUSH          equ 4
TILE_EMPTY          equ 5
TILE_PIPE_TL        equ 6
TILE_PIPE_TR        equ 7
TILE_PIPE_BL        equ 8
TILE_PIPE_BR        equ 9
TILE_STAIR          equ 10
TILE_COIN           equ 11
TILE_FLAG           equ 12

; ---------- Game states ----------
ST_TITLE            equ 0       ; (core build: starts a new game at once)
ST_PLAYING          equ 1
ST_DYING            equ 2
ST_LIFELOST         equ 3       ; (core build: restarts the level at once)
ST_WIN              equ 4
ST_LEVELDONE        equ 5
ST_GAMEOVER         equ 6
ST_EXIT             equ 7

; ---------- Enemy record (16 bytes, all fields are words) ----------
ENEMY_SIZE          equ 16
E_TYPE              equ 0       ; 0 none, 1 Goomba
E_STATE             equ 2       ; 0 waiting, 1 walking, 2 flat, 3 removed
E_X                 equ 4       ; world x, pixels
E_Y                 equ 6       ; world y (top), pixels
E_VX                equ 8       ; signed speed (unused by Goombas, kept for the contract)
E_DIR               equ 10      ; 0 right, 1 left
E_TIMER             equ 12      ; flat timer
E_VY                equ 14      ; vertical speed (falling)

EN_NONE             equ 0
EN_GOOMBA           equ 1
EN_KOOPA            equ 2
EN_MUSHROOM         equ 3       ; power-up, uses an enemy slot
ES_WAITING          equ 0
ES_WALKING          equ 1       ; also a walking mushroom
ES_FLAT             equ 2
ES_REMOVED          equ 3
ES_SHELL            equ 4       ; Koopa shell standing still
ES_SHELL_MOVE       equ 5       ; kicked shell sliding
ES_RISING           equ 6       ; mushroom coming out of its block

SHELL_SPEED         equ 6       ; kicked shell speed
KICK_GRACE          equ 6       ; frames a kicked shell cannot hurt Mario
MUSHROOM_SPEED      equ 2
MUSH_RISE           equ 16      ; frames (1 pixel each) to leave the block
ENEMY_AHEAD         equ 96      ; removed this far right of the screen

FLAT_FRAMES         equ 15      ; a stomped Goomba stays this long
ENEMY_WAKE_X        equ 336     ; wake when x < camera_x + 320 + 16
ENEMY_BEHIND        equ 32      ; removed this far left of the camera

; ---------- Physics (section 6.4) ----------
WALK_SPEED          equ 3
RUN_SPEED           equ 5
ACCEL               equ 1
FRICTION            equ 1
GRAVITY             equ 1
JUMP_SPEED          equ -11
JUMP_CUT            equ -4
MAX_FALL            equ 10
STOMP_BOUNCE        equ -6
GOOMBA_SPEED        equ 1

; Mario's hitbox: x+HB_LEFT..x+HB_RIGHT, y..y+hero_h-1
HB_LEFT             equ 2
HB_RIGHT            equ 13
HB_MID              equ 8       ; centre column
HB_STEP             equ 8       ; wall and coin test points every 8 pixels
SMALL_H             equ 16      ; small Mario height
BIG_H               equ 32      ; Super Mario height
GROUND_Y            equ 160     ; top of the ground (row 10)
HURT_FRAMES         equ 36      ; blinking, cannot be hurt

; ---------- Death and win ----------
DEATH_FRAMES        equ 30      ; length of the death animation
DEATH_HOP           equ -8      ; hop speed when an enemy kills Mario
BASE_TOP_Y          equ 144     ; top of the pole base block (row 9)
WIN_SLIDE           equ 2       ; pixels per frame down the pole

; ---------- Score ----------
SCORE_MAX_HI        equ 000Fh   ; 999999 = 000F423Fh
SCORE_MAX_LO        equ 423Fh
PTS_COIN            equ 200
PTS_STOMP           equ 100
PTS_KICK            equ 100
PTS_SHELL_KILL      equ 200
PTS_MUSHROOM        equ 1000
PTS_BRICK           equ 50
COINS_PER_LIFE      equ 100

; ---------- Levels ----------
LEVEL_COUNT         equ 2

; ---------- Screens ----------
INTRO_FRAMES        equ 36      ; level intro / lives screen (about 2 s)
PANEL_BORDER        equ 2
TITLE_PANEL_X       equ 40
TITLE_PANEL_Y       equ 22
TITLE_PANEL_W       equ 240
TITLE_PANEL_H       equ 94
TITLE_NAME_Y        equ 32      ; 16 pixels high (double size)
TITLE_SUB_Y         equ 54
MENU_ARROW_X        equ 112
MENU_TEXT_X         equ 124
MENU_START_Y        equ 76
MENU_EXIT_Y         equ 94
HELP1_Y             equ 124
HELP2_Y             equ 136
INTRO_WORLD_X       equ 124     ; "WORLD 1-n" = 9 characters
INTRO_WORLD_Y       equ 80
INTRO_MARIO_X       equ 132
INTRO_MARIO_Y       equ 100
INTRO_LIVES_X       equ 156
SCREEN_PANEL_X      equ 32
SCREEN_PANEL_Y      equ 40
SCREEN_PANEL_W      equ 256
SCREEN_PANEL_H      equ 128
SCREEN_LINE1_Y      equ 64
SCREEN_LINE2_Y      equ 84
SCREEN_SCORE_Y      equ 108
SCREEN_ENTER_Y      equ 144
SCORE_LINE_X        equ 112     ; "SCORE 000000" = 12 characters

; ---------- HUD layout ----------
HUD_TEXT_Y          equ 4
HUD_SCORE_LBL_X     equ 8
HUD_SCORE_X         equ 56
HUD_COIN_X          equ 116
HUD_COINS_X         equ 132
HUD_WORLD_X         equ 172
HUD_LEVEL_X         equ 236     ; level digit after 'WORLD 1-'
HUD_HEART_X         equ 262
HUD_HEART_GAP       equ 14
HUD_HEART_Y         equ 5
FONT_HEIGHT         equ 8
FONT_WIDTH          equ 8
