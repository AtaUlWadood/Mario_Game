# Mario_In_Assembly-Nasm-8086

A side-scrolling Super Mario style platformer written in 16-bit x86 assembly (NASM).
It builds into a single `MARIO.COM` program and runs in DOSBox, drawing straight into
VGA video memory in Mode 13h (320x200, 256 colours).

Semester project for **EL2003 Computer Organization and Assembly Language**.

## Features

- Two levels (World 1-1 and World 1-2), each 60 tiles wide, with a scrolling camera
- Walk, run, and jump with variable height (hold the jump key longer to jump higher)
- Bricks, ? blocks with coins or a mushroom, pipes, pits, stairs and a flag pole
- Goombas (stomp them) and Koopas (stomp to get a shell, then kick it)
- Kicked shells knock out other enemies
- Mushroom turns Mario into Super Mario: he breaks bricks and survives one hit
- Score (32-bit, ADD/ADC), coins, lives shown as hearts, extra life every 100 coins
- Flag points depend on how high Mario grabs the pole
- Title menu, level intro / lives screen, pause, game over and level complete screens
- Flicker-free drawing through an off-screen frame buffer
- Own keyboard (INT 09h) and timer (INT 08h) handlers; game speed comes from the timer

## Controls

| Key | Action |
|---|---|
| Left / Right | Walk |
| Shift (hold) + Left / Right | Run |
| Space or Up | Jump (hold for a higher jump) |
| P | Pause / resume |
| Up / Down, Enter | Choose in the title menu, continue on screens |
| Esc | Back to the title menu (on the title: quit to DOS) |

## Build and run

Tools: [NASM](https://www.nasm.us/) and [DOSBox](https://www.dosbox.com/) 0.74-3.

1. In DOSBox, mount the project folder and switch to it, for example:
   ```
   mount d C:\path\to\Mario_In_Assembly-Nasm-8086
   d:
   ```
   Make sure `nasm` is on the DOSBox path (or copy `nasm.exe` into the folder).
2. Type `build`. It assembles and starts the game:
   ```
   nasm -O3 src\mario.asm -i src\ -o mario.com
   ```
   `-O3` is needed so NASM can lengthen jumps that are too far for a short jump.
3. To run it again without rebuilding, type `mario`.

A ready-built `MARIO.COM` is included.

## Files

| File | Contents |
|---|---|
| `src/mario.asm` | Main program: data, video and drawing procedures (frame buffer, palette, PutPixel, FillRect, DrawSprite), includes, `start` |
| `src/consts.inc` | Shared constants (EQU only): screen, colours, keys, tiles, states, physics, layout |
| `src/sprites.inc` | Sprite artwork: Mario, Super Mario, Goomba, Koopa, shell, mushroom, coin |
| `src/tiles.inc` | Tile and heart pictures and the tile-code to sprite table |
| `src/level.inc` | Both level maps, starting enemies and sky colours |
| `src/map.asm` | GetTile, IsSolidAt, SetTile, ResetMap, DrawTile, DrawMap |
| `src/input.asm` | Keyboard and timer interrupt handlers, WaitTick |
| `src/hero.asm` | Mario movement, tile collision, camera, grow / shrink |
| `src/enemies.asm` | Goombas, Koopas, shells, the mushroom, stomp / hurt / kick |
| `src/hud.asm` | Text (BIOS 8x8 font), numbers, score, HUD |
| `src/game.asm` | Rules, screens, game states and the main loop, clean exit |
| `build.bat` | Assemble and run |

## How it works

- **Memory**: a `.COM` program (one 64 KB segment, `org 100h`). A second 64000-byte
  segment is allocated with INT 21h (4Ah, 48h) as the frame buffer. Everything is drawn
  there, then copied to video memory (A000h) once per frame with `REP MOVSW`.
- **Timing**: the timer interrupt counts ticks (about 18.2 per second); the main loop
  waits for each tick, so the game runs at the same speed on every PC.
- **Game loop**: one handler per game state is called through a jump table
  (title, playing, dying, level intro, win, level done, game over).
- **Procedures** take parameters on the stack (pushed left to right), preserve all
  registers and remove their own parameters with `ret n`.
- **Clean exit**: the keyboard and timer vectors are always restored and text mode is
  set back before returning to DOS.
