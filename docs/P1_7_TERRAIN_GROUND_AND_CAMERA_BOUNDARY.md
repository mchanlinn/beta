# P1.7 — Terrain Ground Surfaces and Camera Boundary

## Changes
- Add a batched inset ground-surface diamond to forest and mountain tiles.
- Keep the base terrain tile as the bottom layer, ground facets above it, grid above ground, and trees/rocks as the top layer.
- Keep the per-chunk ArrayMesh approach; no per-tile nodes or external texture dependencies.
- Correct camera diamond bounds using the actual isometric projection:
  - Horizontal half-extent: max(width - 1, height - 1) * tile_width / 2.
  - Vertical half-extent: (width + height - 2) * tile_height / 2.
- Preserve 220x220 map, mobile drag/pinch, chunk streaming and 30 FPS cap.

## Device test checklist
1. Check forest tiles show a distinct ground facet under trees.
2. Check mountain tiles show a layered rocky ground facet under rocks.
3. Pan to all four map edges and confirm the camera does not expose excessive outside space.
4. Test at minimum and maximum zoom.
5. Check chunk transitions and the 30 FPS HUD on Android.

## Validation
Source changes are committed after repository file verification. Godot parser/runtime and Android device tests are not available in this environment; verify with the downloaded project before accepting the stage.
