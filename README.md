# PROJECT: ATOM

**Native Windows game project.** The active game is built with Godot 4 and GDScript. The previous browser prototype is retired.

## Current native foundation

- Standalone Godot 4 project with the Compatibility renderer (OpenGL), chosen for broad support on older GPUs.
- Pixel-field material simulation: sand, water, stone, wood, fire, smoke, oil, acid, and metal.
- Brush, eraser, line tool, nine materials, adjustable brush size, pause, and chamber reset.
- Basic material movement and reactions: granular falling, liquid flow, burning fuel, rising smoke, and acid erosion.
- Save/load the current experiment with Ctrl+S / Ctrl+O.

## Open in Godot

Use Godot 4.7.2 stable, standard (non-.NET) build. Open this folder as a project and run scenes/main.tscn.

The project uses the Compatibility renderer rather than Forward+ to reduce GPU requirements.

## Windows executable

A GitHub Actions workflow at .github/workflows/native-windows.yml exports build/PROJECT_ATOM.exe and publishes it as an artifact named PROJECT-ATOM-Windows when the workflow runs successfully.

The export preset is Windows Desktop (64-bit).

## Controls

- Left mouse: draw selected material.
- Right mouse: erase.
- Mouse wheel or [ / ]: brush size.
- 1–9: select material.
- B / E / L: brush / eraser / line.
- Space: pause.
- Ctrl+S: save experiment.
- Ctrl+O: load experiment.

## Status

Early native prototype. This is now a real Godot project, not the finished game. The current build establishes the standalone runtime and first material systems; more complete structural destruction, pressure-based liquids, temperature transfer, articulated test subjects, audio, authored chambers, and polish remain future implementation work. A Windows artifact is only considered available after a successful CI export.
