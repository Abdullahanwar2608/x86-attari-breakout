# x86 Atari Breakout

A classic Atari Breakout arcade game written in x86 assembly (DOS COM format).

## Gameplay

- **Objective:** Destroy all bricks by bouncing the ball off the paddle.
- **Controls:**
  - `Left Arrow` – Move paddle left
  - `Right Arrow` – Move paddle right
  - `Enter` – Start game (from main menu)
  - `Space` – Return to menu (after game over / win)
  - `Esc` – Exit game
- **Scoring:** 10 points per brick destroyed.
- **Lives:** 3 lives. A life is lost when the ball drops below the paddle.
- **Win condition:** Clear all bricks on the screen.

## Features

- Colorful rainbow border and multi-color brick rows
- Dynamic paddle angle control (edge hits produce wider angles)
- PC speaker sound effects for paddle hits, brick breaks, and life loss
- Score and lives HUD displayed at the top of the screen
- Animated main menu with game instructions

## Requirements

To assemble and run this game you need:

- [NASM](https://www.nasm.us/) – Netwide Assembler (version 2.x or later)
- A DOS emulator such as [DOSBox](https://www.dosbox.com/) to run the resulting `.com` file

## Building

```bash
make
```

This produces `game.com` which can be run inside DOSBox.

## Running

```bash
make run
```

This launches `game.com` in DOSBox automatically (requires DOSBox to be installed and on your `PATH`).

## Manual Build

If you prefer to assemble manually:

```bash
nasm -f bin game.asm -o game.com
dosbox game.com
```

## Configuration

Several values inside `game.asm` can be tweaked without understanding the full code:

| Variable | Location | Effect |
|---|---|---|
| `paddle_width` | `dw 11` | Width of the paddle (decrease for harder, increase for easier) |
| `lives` | `db 3` | Number of lives at game start |
| `row_colors` | `db 0x04, 0x06, 0x0E, 0x02` | Brick row colors (top to bottom) |
| `border_colors` | `db 0x09, ...` | Cycling rainbow border colors |
| `delay_out` inner count | `mov cx,0x07` | Game speed (lower = faster) |
