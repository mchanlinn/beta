# P1.22.1 — Isometric Corner Visibility Hotfix

## Reported issue
Fast camera panning exposed black gaps at the four viewport corners.

## Change
- Replaced strict projected chunk-AABB intersection as the visibility gate with a conservative chunk rectangle derived from the inverse-projected viewport corners.
- Keeps every chunk in the viewport's conservative tile/chunk bounds visible, including edge and corner chunks.
- Accepts drawing a small number of extra edge chunks to avoid false-negative culling and black gaps.
- Keeps preload queue ordering, dynamic visible-chunk priority, frame build budget, chunk pool, and 30 FPS target unchanged.

## Test
1. Pan slowly and quickly in all four diagonal directions.
2. Check all four viewport corners for black patches.
3. Reverse direction while moving quickly and check chunk transitions.
4. Confirm the map boundary still clamps correctly and no chunks remain visible outside the map.

## Validation
Source committed to GitHub. Godot import/runtime and Android device validation remain necessary.
