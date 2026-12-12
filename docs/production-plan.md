# PROJECT: ATOM — Direction & production plan

## Product direction

ATOM should feel like a small, tactile experimental world — not a developer tool, not a dashboard, and not a clone of WreckBox. The player should be able to make a mess, observe consequences, and discover interactions without reading a manual.

Visual direction: an old physical-science test chamber with warm mineral materials, muted green-black architecture, restrained amber instrumentation, chunky readable pixel forms, and occasional bright material accents. The environment is the stage; the interface stays quiet.

## What was wrong with build 0.01

- The layout resembled a generic web admin panel rather than a game.
- Too many tiny labels competed with the playfield.
- The 180×100 canvas was stretched across a large area; color selection based on cell index created obvious vertical striping.
- The material panel described a sandbox without making the sandbox itself compelling.
- The prototype had no meaningful opening scene or visual identity.

The old presentation was replaced rather than patched.

## Current foundation (0.02)

- Full-stage chamber composition with a compact HUD and bottom tool dock.
- 320×180 logical pixel simulation.
- Per-particle palette variant stored independently from cell position.
- Basic granular, liquid, gas, and flame movement.
- Material selection, brush/eraser/line tools, brush sizing, pause, reset.

## Technical direction

Keep the first playable builds lightweight and browser-native. Use a fixed logical simulation grid, typed arrays for cell state, deterministic update ordering with alternating scan direction, and a separate renderer. Keep simulation and presentation separate so visual polish does not contaminate material rules. Avoid heavy 3D engines and large dependencies until the core loop proves fun.

Next architecture steps:
1. Replace scattered numeric material rules with material definitions (density, state, flammability, temperature, conductivity, durability).
2. Add temperature/energy fields and reaction rules; make fire consume fuel and transfer heat rather than randomly changing neighbors.
3. Add a structural layer for static and breakable solids, stress accumulation, cracks, and collapse.
4. Add entities as independent bodies with collision shapes and joints; do not fake ragdolls as ordinary pixels.
5. Add chunk-based dirty rendering, pause/step controls, and a save format with versioned world data.

## Production milestones and acceptance gates

### 0.02 — Visual and interaction reset
- One readable game scene at desktop and laptop resolutions.
- No vertical palette banding; particle color is independent of screen position.
- All six material selectors and three tools work.
- Pause and reset do not corrupt the world.

### 0.03 — Material behavior
- Sand piles and avalanches naturally.
- Water flows around obstacles and settles in basins.
- Fire consumes wood over time; smoke rises and dissipates.
- At least three player-discoverable reactions, with no arbitrary visual-only effects.

### 0.04 — Destruction
- Breakable materials have durability.
- Damage creates visible cracks before collapse.
- A small test structure can be built, stressed, and destroyed repeatedly.

### 0.05 — Living test subjects
- A simple controllable test dummy with collision and articulated limbs.
- Material interactions affect the dummy in consistent ways.
- No gore; focus on physical comedy and experimentation.

### 0.06 — Sandbox usability
- Undo/redo, save/load, scene reset, and a small set of authored test chambers.
- Sound feedback with volume controls.
- Clear help for controls without persistent microtext.

## Performance target

Primary test target: modest Windows laptop with Intel i3-class dual-core CPU, 8 GB RAM, and older entry-level discrete graphics. The simulation should remain 2D and CPU-friendly. Target 60 FPS at the base 320×180 logical grid on a mostly empty scene, and at least 30 FPS with a dense 40,000-cell active simulation on the reference laptop. Measure before increasing resolution or adding effects.

## Quality gate

A milestone is not complete because the code exists. It must be opened in a browser, exercised with mouse and keyboard, checked at 1366×768 and a smaller viewport, and tested for obvious visual artifacts and frame-rate regressions. Never describe an untested build as tested.
