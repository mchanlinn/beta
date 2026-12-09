# P1.5 — Terrain Visual Polish and Mobile Performance

## Targets
- Default frame-rate cap: 30 FPS.
- Map dimensions remain 220 × 220 diamond-projected tiles.
- Chunk size remains 16 × 16 tiles.
- Keep ArrayMesh terrain rendering and chunk pooling/streaming.

## Changes
- Set the project default frame-rate cap to 30 FPS and apply the same cap when the world test scene starts.
- Add a lightweight diagnostics line to the world HUD showing measured FPS and active chunk count. It refreshes twice per second.
- Add deterministic per-tile brightness variation to terrain colors. The variation is calculated from tile coordinates, so it does not require textures, random-number generation, or extra draw calls.
- Slightly soften the grid overlay to reduce visual dominance.

## Device test checklist
1. Import the latest project in Godot 4.7 or a compatible Godot 4 release.
2. Open Single Player and confirm the terrain loads.
3. Confirm the HUD reports an FPS target of 30 and displays an active chunk count.
4. Drag around the map edges and center; confirm chunk streaming continues.
5. Pinch to zoom in and out; confirm the camera remains responsive.
6. Observe the FPS value on the target Android device. A 30 FPS cap is a target, not a guarantee that every device will sustain 30 FPS.

## Validation status
Source changes are committed. Godot editor/runtime and Android device validation have not yet been performed in this environment. Report any parser error or device-specific slowdown before starting P1.6.
