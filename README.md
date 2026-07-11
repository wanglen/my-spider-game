# Spider Cavern

Third-person cavern survival MVP built with **Godot 4.7** (Forward+).
You are a newborn spider. Clear the dungeon of hostile blobs using bite attacks.

**Current feature branch (`feature/cartoonish-sprites`):** 3D Quaternius spider with **Option D bold shonen toon** — hard cel bands, chunky screen-space ink outline, hot specular, dramatic magenta rim; evolves into high-contrast purple energy.

## Controls

| Action | Input |
|--------|--------|
| Move | WASD (relative to camera) |
| Orbit camera | Mouse |
| Jump | Space |
| Crawl | Walk onto walls/ceiling (auto-stick) |
| Bite | Left mouse button |
| Web Spit | Right mouse button (after evolution at Lv 2) |
| Pause | Esc |
| Restart | R |

## Progression

- Kill enemies to gain **XP** and **level up** (more vitality + bite damage)
- Reach **Level 2** to **evolve**: slightly larger body + **Web Spit**
- Clear all enemies in the chamber to win

## Open the project

1. Godot is at `C:\Users\ghost\WORK\Godot_v4.7\Godot_v4.7-stable_win64.exe`
2. Double-click that exe (or run it from a terminal)
3. **Import** → select `C:\Users\ghost\WORK\TheGame\my-spider-game\project.godot`
4. Press **F5** (or Play) to run

## Windows build

Exported build folder (after export):

`my-spider-game\build\windows\SpiderCavern.exe`

Optional installer script: `installer\spider_cavern.iss` (compile with [Inno Setup](https://jrsoftware.org/isinfo.php)).

## Scope

- Done: health/damage, XP/levels, first evolution + web spit
- Later: more skills, loot, larger caverns
