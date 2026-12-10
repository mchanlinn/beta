# P1.9 — Handcrafted River Valley Test Map

## Intent
Replace the noisy prototype layout with a deterministic, authored natural-map composition inspired by the user's reference image. This is a terrain-only test map: no settlements, buildings, walls, farms, bridges, or units are spawned.

## Map composition
- 220 × 220 isometric tile map.
- A winding main river crosses the map from the upper-left region toward the lower-right.
- A second narrow river branch crosses the lower part of the map.
- Forest clusters are placed around the river valley and map edges.
- Rocky mountain/ridge clusters form natural landmarks and chokepoints.
- Three dirt trail routes connect open grassland areas.
- Forest prop density is increased to make woodland clusters read more clearly.
- The map uses only terrain and simple batched tree/rock props; no building entities are added.

## Terrain types
- Grass: open walkable ground.
- Water: non-walkable river.
- Forest: walkable woodland with movement penalty.
- Mountain: raised, non-walkable rocky ridge.
- Dirt: walkable path with a slightly reduced movement multiplier.

## Implementation
- Terrain layout is generated once during map initialization and cached by tile coordinate.
- River and path placement use polyline distance checks.
- Forest and mountain patches use deterministic ellipse regions.
- Height remains deterministic from the map seed.
- Existing chunk streaming, camera controls, and 30 FPS target remain in place.

## Validation checklist
1. Open Single Player and inspect the whole map by dragging.
2. Confirm the winding river and lower river branch are visible.
3. Confirm forest clusters and rocky ridges are distributed across the map.
4. Confirm dirt paths are visible and walkable.
5. Confirm there are no buildings or settlement objects.
6. Pan to all four map corners and inspect chunk seams.
7. Observe FPS on Android.

## Scope note
This is a composition/layout prototype using the current procedural 2D mesh art. It is not yet a pixel-perfect recreation of the reference artwork: detailed tree sprites, textured ground, animated water, waterfalls, bridges, and hand-painted cliff atlas assets remain later art/terrain work.

## Validation status
Source files are committed. Godot runtime compilation and Android testing have not been run in this environment.
