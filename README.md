\# APEX Racing | x86 Assembly



!\[Language](https://img.shields.io/badge/Language-x86%20Assembly-orange)

!\[Assembler](https://img.shields.io/badge/Assembler-MASM-blue)

!\[Platform](https://img.shields.io/badge/Platform-Windows-lightgrey)

!\[Architecture](https://img.shields.io/badge/Architecture-32--bit-green)



A console-based arcade racing game developed entirely in 32-bit x86 Assembly using MASM and Irvine32.



The game implements its own character-based rendering system, autonomous opponents, collision detection, power-ups, persistent score storage and asynchronous audio playback without relying on an external game engine or image-based sprites.



\## Features



\### Core Gameplay



\- Five racing cars with independent speeds and positions

\- Two levels with distinct environments and difficulty

\- Three laps per level

\- Randomized coins, obstacles and speed boosters

\- Collision detection and temporary speed penalties

\- Autonomous opponents with dynamic lane switching

\- Pause, resume and race replay

\- Persistent high-score storage

\- Complete race statistics and finishing order



\### Additional Features



\- Coin magnet with extended collection range

\- Shield protection against collisions

\- Dynamic windshield color indicators

\- Asynchronous sound effects

\- Live race timer

\- Real-time progress bar

\- Live race position

\- Finish celebration



\## Technical Implementation



| Component | Implementation |

|---|---|

| Graphics | Extended ASCII characters and console color attributes |

| Rendering | Differential frame rendering |

| Input | Non-blocking keyboard input using ReadKey |

| Opponents | Rule-based movement and randomized lane switching |

| Collision Detection | Coordinate and distance-based comparisons |

| Game State | Parallel arrays and indexed memory addressing |

| Sound | Windows PlaySoundA API with asynchronous playback |

| Storage | Binary file handling using Irvine32 |

| Architecture | Modular Assembly procedures and macros |



\## Controls



| Key | Action |

|---|---|

| A / D | Steer left or right |

| W / S | Increase or decrease speed |

| P | Pause or resume |

| X | Quit race |



\## Track Symbols



| Symbol | Meaning |

|---|---|

| $ | Coin |

| ### | Obstacle |

| + | Speed booster |

| S | Shield |

| U | Coin magnet |



\## Requirements



\- Windows

\- Visual Studio with MASM support

\- Irvine32 library

\- Windows SDK

\- x86 (Win32) build configuration



\## Setup Instructions



1\. Clone or download this repository.

2\. Create or open a MASM project in Visual Studio.

3\. Configure the Irvine32 dependencies.

4\. Add RacingCar.asm to the project.

5\. Place the sounds folder beside the .vcxproj file.

6\. Set the debugging working directory to $(ProjectDir).

7\. Select the x86 build configuration.

8\. Build and run the project.



Winmm.lib is linked directly in the source code. No separate audio library installation is required.



HighScore.dat is automatically generated when a new high score is saved.



\## Project Context



Developed as an individual final project for the Computer Organization and Assembly Language course.



FAST National University of Computer and Emerging Sciences, Islamabad.



\## Developer



\*\*Syed Abid Karim\*\*



BS Artificial Intelligence | FAST-NUCES Islamabad

