;==============================================================
; tiles.inc : tile and HUD pictures (data only)
; Same format and colour letters as sprites.inc.
; Tiles are opaque 16x16 (no colour 0), so DrawTile can copy
; them with REP MOVSW. Pipe bodies and the pole use sky (C)
; where the background shows through.
;==============================================================

C   equ COL_SKY          ; sky (opaque background in tiles)
A   equ COL_GRASS        ; grass green
E   equ COL_DIRT         ; dirt / brick face
K   equ COL_BRICKD       ; dark brick lines
P   equ COL_PIPE         ; pipe green
Q   equ COL_PIPED        ; pipe dark green

spr_tile_ground:
    db 16, 16
    db T,T,T,T,T,T,T,T,T,T,T,T,T,T,T,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,K,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,K,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,K,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,K,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,K,E,E,E,E,K
    db T,E,E,E,E,E,E,E,E,E,E,E,E,E,E,K
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K

spr_tile_brick:
    db 16, 16
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K
    db E,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db E,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db E,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K
    db E,E,E,K,E,E,E,E,E,E,E,K,E,E,E,E
    db E,E,E,K,E,E,E,E,E,E,E,K,E,E,E,E
    db E,E,E,K,E,E,E,E,E,E,E,K,E,E,E,E
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K
    db E,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db E,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db E,E,E,E,E,E,E,K,E,E,E,E,E,E,E,K
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K
    db E,E,E,K,E,E,E,E,E,E,E,K,E,E,E,E
    db E,E,E,K,E,E,E,E,E,E,E,K,E,E,E,E
    db E,E,E,K,E,E,E,E,E,E,E,K,E,E,E,E

spr_tile_qblock:
    db 16, 16
    db O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O
    db O,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,N,N,N,N,N,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,N,N,Y,Y,Y,N,N,Y,Y,Y,Y,O
    db O,Y,Y,Y,N,N,Y,Y,Y,N,N,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,Y,Y,N,N,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,Y,N,N,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,N,N,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,N,N,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,N,N,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,N,N,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,O
    db O,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,Y,O
    db O,O,O,O,O,O,O,O,O,O,O,O,O,O,O,O

spr_tile_empty:
    db 16, 16
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,K,N,N,N,N,N,N,N,N,N,N,K,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,N,K,N,N,N,N,N,N,N,N,N,N,K,N,K
    db K,N,N,N,N,N,N,N,N,N,N,N,N,N,N,K
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K

spr_tile_pipe_tl:
    db 16, 16
    db Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,P,P,G,G,P,P,P,P,P,P,P,P,P,P,P
    db Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q

spr_tile_pipe_tr:
    db 16, 16
    db Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db P,P,P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q
    db Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q,Q

spr_tile_pipe_bl:
    db 16, 16
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P
    db C,C,Q,P,P,G,G,P,P,P,P,P,P,P,P,P

spr_tile_pipe_br:
    db 16, 16
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C
    db P,P,P,P,P,P,P,P,Q,P,Q,Q,Q,Q,C,C

spr_tile_stair:
    db 16, 16
    db T,T,T,T,T,T,T,T,T,T,T,T,T,T,T,K
    db T,T,E,E,E,E,E,E,E,E,E,E,E,E,K,K
    db T,E,T,E,E,E,E,E,E,E,E,E,E,K,E,K
    db T,E,E,T,E,E,E,E,E,E,E,E,K,E,E,K
    db T,E,E,E,T,T,T,T,T,T,T,T,E,E,E,K
    db T,E,E,E,T,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,T,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,T,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,T,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,T,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,T,E,E,E,E,E,E,K,E,E,E,K
    db T,E,E,E,T,K,K,K,K,K,K,K,E,E,E,K
    db T,E,E,T,E,E,E,E,E,E,E,E,K,E,E,K
    db T,E,T,E,E,E,E,E,E,E,E,E,E,K,E,K
    db T,K,E,E,E,E,E,E,E,E,E,E,E,E,K,K
    db K,K,K,K,K,K,K,K,K,K,K,K,K,K,K,K

spr_tile_pole:
    db 16, 16
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C
    db C,C,C,C,C,C,C,G,H,C,C,C,C,C,C,C

spr_heart_full:
    db 8, 7
    db _,R,R,_,_,R,R,_
    db R,R,R,R,R,R,R,R
    db R,R,R,R,R,R,R,R
    db R,R,R,R,R,R,R,R
    db _,R,R,R,R,R,R,_
    db _,_,R,R,R,R,_,_
    db _,_,_,R,R,_,_,_

spr_heart_empty:
    db 8, 7
    db _,W,W,_,_,W,W,_
    db W,_,_,W,W,_,_,W
    db W,_,_,_,_,_,_,W
    db W,_,_,_,_,_,_,W
    db _,W,_,_,_,_,W,_
    db _,_,W,_,_,W,_,_
    db _,_,_,W,W,_,_,_

; One sprite address per tile code (index = code * 2).
; 0 = sky, nothing is drawn.
tile_sprites:
    dw 0                    ; 0  sky
    dw spr_tile_ground      ; 1  ground
    dw spr_tile_brick       ; 2  brick
    dw spr_tile_qblock      ; 3  question block (coin)
    dw spr_tile_qblock      ; 4  question block (mushroom, unused)
    dw spr_tile_empty       ; 5  empty block
    dw spr_tile_pipe_tl     ; 6  pipe top-left
    dw spr_tile_pipe_tr     ; 7  pipe top-right
    dw spr_tile_pipe_bl     ; 8  pipe body-left
    dw spr_tile_pipe_br     ; 9  pipe body-right
    dw spr_tile_stair       ; 10 stair block
    dw spr_coin             ; 11 coin (has transparency)
    dw spr_tile_pole        ; 12 flag pole
