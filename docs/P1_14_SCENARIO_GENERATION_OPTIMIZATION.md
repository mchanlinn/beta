# P1.14 — Scenario Generation Optimization

## Goal
Reduce the synchronous work performed while initializing the 220 × 220 test map, without removing tile details or changing the intended terrain priority.

## Change
- Initialize the scenario as grass.
- Paint river segments only inside each segment's bounded rectangle.
- Paint mountain and forest ellipses only inside their own bounded rectangles.
- Paint dirt paths only over grass.
- Preserve terrain priority: water > mountain > forest > dirt > grass.
- Keep the existing terrain elevation, tile colors, ground layers, natural sprite atlas and chunk renderer unchanged.

## Test
1. Open the project in Godot 4.7 and run the main scene.
2. Select Single Player.
3. Confirm the 220 × 220 map appears with rivers, forests, mountains, dirt paths and natural sprites.
4. Confirm the HUD reports the expected 30 FPS cap after the scene settles.
5. Compare the time from selecting Single Player to the map becoming visible against the previous build on the same Android device.

## Validation status
Source changes are committed. Godot editor import, runtime profiling and Android device measurements have not been run in this environment. The startup-time improvement must be confirmed on device.
