# P1.8 — 2.5D Terrain Elevation

## Goal
Replace the flat forest/mountain color patches with visible height differences while keeping the existing 2D isometric renderer and chunk-streaming architecture.

## Implemented
- Deterministic height noise in `TerrainData`, seeded from the map seed.
- Water remains at elevation 0.
- Grass receives gentle rolling height variation (0–1 levels).
- Forest tiles receive raised ground (1–2 levels).
- Mountain tiles receive higher ground (3–5 levels).
- Terrain top diamonds are vertically offset by 10 pixels per elevation level.
- Visible south-facing isometric cliff walls are batched into a separate mesh.
- Existing terrain ground patches and tree/rock props follow the raised tile surface.
- Chunk streaming and the 220 × 220 map dimensions remain unchanged.
- World test HUD identifies P1.8.

## Rendering model
This is a 2.5D height-field built with 2D meshes, not a 3D terrain scene. Each tile keeps its 2:1 diamond footprint. Height is represented by vertical screen-space displacement, and height differences on the two visible isometric edges create cliff faces.

## Test checklist
1. Open Single Player and confirm the map loads.
2. Look for rolling grass levels, raised forest patches, and visibly taller mountain ridges.
3. Pan across chunk boundaries and check that cliff walls do not leave obvious gaps.
4. Check that tree and rock props sit on top of their raised terrain.
5. Pan to all four map edges and confirm the camera remains controllable.
6. Check mobile performance; the target remains 30 FPS.

## Validation status
Source changes are committed to the main branch. Godot runtime compilation and Android device testing have not been performed in this environment. Treat this as an implementation build pending your in-game test.
