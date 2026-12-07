# APEX Racing — x86 Assembly

![Language](https://img.shields.io/badge/Language-x86_Assembly-orange)
![Assembler](https://img.shields.io/badge/Assembler-MASM-blue)
![Architecture](https://img.shields.io/badge/Architecture-32_bit-green)
![Platform](https://img.shields.io/badge/Platform-Windows-blue)
![Library](https://img.shields.io/badge/Library-Irvine32-purple)

## Overview

APEX Racing is a console-based arcade racing game developed entirely in **32-bit x86 Assembly Language** using MASM and Irvine32.

The project implements custom graphics rendering, computer-controlled opponents, collision detection, power-ups, asynchronous audio and persistent score storage without relying on an external game engine or image-based sprites.

## Gameplay Demonstration

[![Watch Gameplay](https://img.shields.io/badge/Watch_Gameplay-LinkedIn-0077B5?style=for-the-badge&logo=linkedin)](https://lnkd.in/p/djyFGddn)

Watch the actual gameplay of APEX Racing, showcasing its custom Assembly-based rendering system, racing mechanics, power-ups, and asynchronous sound effects.

## Gameplay Screenshots

| Level 1 — Grassland | Level 2 — Desert |
| :---: | :---: |
| ![Level 1](screenshots/level-1.png) | ![Level 2](screenshots/level-2.png) |

| Main Menu | Race Results |
| :---: | :---: |
| ![Main Menu](screenshots/main-menu.png) | ![Results](screenshots/race-results.png) |


## Core Features

- Five racing cars with independent movement and speeds
- Two levels with grassy and desert environments
- Three laps per level
- Randomized coins, obstacles and speed boosters
- Dynamic opponent lane switching in Level 2
- Collision detection and temporary speed reduction
- Pause, resume and race replay
- Persistent high-score storage
- Race statistics and finishing order

## Additional Features

- **Coin Magnet:** Temporarily extends coin collection range.
- **Shield:** Protects the player against one collision penalty.
- **Asynchronous Audio:** Sound effects without waiting for playback completion.
- **Dynamic Windshield:** Indicates active power-ups through color changes.
- **Live Ranking:** Displays the player's current race position.
- **Progress Bar:** Visual representation of race completion.
- **Race Timer:** Tracks active race duration.
- **Finish Celebration:** Displays final position with victory audio.

## Technical Implementation

| Component | Implementation |
| --- | --- |
| Graphics | Extended ASCII and console color attributes |
| Rendering | Differential frame rendering |
| Input | Non-blocking keyboard input using ReadKey |
| Opponents | Rule-based movement and random lane switching |
| Collision Detection | Coordinate and swept-distance comparisons |
| Memory Management | Parallel arrays and indexed addressing |
| Audio | Windows PlaySoundA API with asynchronous playback |
| File Handling | Persistent binary score storage |
| Program Structure | Modular procedures and reusable macros |

## Level Design

| Feature | Level 1 | Level 2 |
| --- | --- | --- |
| Environment | Grassland | Desert |
| Track Width | 44 columns | 32 columns |
| Coins per Lap | 8 | 14 |
| Obstacles per Lap | 3 | 6 |
| Speed Boosters | 2 | 2 |
| Opponent Movement | Fixed lanes | Random lane switching |

## Controls

| Key | Action |
| --- | --- |
| A | Steer left |
| D | Steer right |
| W | Increase speed |
| S | Decrease speed |
| P | Pause / Resume |
| X | Quit race |

## Track Symbols

| Symbol | Meaning |
| --- | --- |
| `$` | Coin |
| `###` | Barrier |
| `+` | Speed booster |
| `S` | Shield |
| `U` | Coin magnet |

## Requirements

- Windows
- Microsoft Visual Studio
- MASM (Microsoft Macro Assembler)
- Irvine32 library
- Windows SDK
- x86 / Win32 build configuration

## Installation and Setup

1. Clone this repository:

   ```bash
   git clone https://github.com/syedabidkarim/APEX-Racing-x86-Assembly.git
   ```

2. Create or open a MASM project in Visual Studio.
3. Configure the Irvine32 dependencies.
4. Add `RacingCar.asm` to the project.
5. Copy the `sounds` folder into the project directory.
6. Open Project Properties > Configuration Properties > Debugging.
7. Set Working Directory to `$(ProjectDir)`.
8. Select the x86 build configuration.
9. Build and run the project.

The Windows multimedia library (`Winmm.lib`) is linked directly in the source code.

The `HighScore.dat` file is automatically generated when a new high score is saved.

## Project Structure

```text
APEX-Racing-x86-Assembly/
├── RacingCar.asm
├── sounds/
├── README.md
└── .gitignore
```

## Project Context

Individual final project for the Computer Organization and Assembly Language (COAL) course, Fall 2026.

## Developer

**Syed Abid Karim**

BS Artificial Intelligence  
FAST-NUCES, Islamabad

[GitHub Profile](https://github.com/syedabidkarim)
