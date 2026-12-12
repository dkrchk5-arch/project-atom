# PROJECT: ATOM

An original 2D pixel-art material sandbox.

## Build 0.02 — rebuilt foundation

The first dashboard-like mock-up was discarded. This build changes the presentation and rendering direction:
- An immersive test chamber instead of a generic editor dashboard.
- A compact bottom tool dock and a small in-world status display.
- Per-particle color variation stored with the particle, avoiding the vertical striping artifact in the first renderer.
- A chamber with structural boundaries and a small starting material bed.
- Sand, water, stone, wood, fire, and smoke; brush, eraser, line, brush sizing, pause, and reset.

## Run

Open `index.html` in a modern browser. No build step or external runtime dependencies are required. The interface loads Manrope and DM Mono from Google Fonts; system fallbacks are included.

## Controls

- Left mouse: place selected material.
- Right mouse: erase.
- Mouse wheel: change brush size.
- 1–6: select material.
- B / E / L: brush / eraser / line.
- Space: pause.

## Project structure

- `index.html` — game shell and HUD.
- `styles.css` — visual system.
- `src/main.js` — grid simulation, materials, tools, rendering.

## Honest status

Pre-alpha foundation. This is not yet a complete sandbox. Structural breakage, robust liquid pressure, temperature transfer, entities, audio, save/load, and a proper content pipeline are not implemented yet.
