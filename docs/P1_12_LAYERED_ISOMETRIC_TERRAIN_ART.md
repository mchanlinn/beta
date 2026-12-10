# P1.12 — Layered Isometric Terrain Art

## Goal
Improve the visual depth of procedural natural props while preserving the mobile-friendly chunk renderer.

## Implemented
- Added a dedicated batched shadow mesh for trees, shrubs, berry bushes, rocks, and boulder clusters.
- Shadow size is selected from the same deterministic environment asset definition used by the prop renderer.
- Natural props are now submitted in isometric painter order, sorting by tile diagonal depth (x + y), back to front.
- Kept terrain, shoreline, cliff, ground patch, and prop rendering as batched chunk meshes/segments.
- Updated the world test HUD to P1.12.

## Why this step comes before a true sprite atlas
The repository does not currently contain a hand-painted terrain/prop sprite atlas. This pass establishes the layered draw order and shadow layer that a future atlas renderer can reuse. Existing polygon props remain placeholders until actual sprite assets are supplied or created.

## Test checklist
1. Tree and rock props should have subtle ground shadows.
2. Trees closer to the bottom of the screen should visually overlap props farther behind them where their silhouettes intersect.
3. Confirm shadows stay attached to their props while panning and zooming.
4. Inspect chunk boundaries for abrupt visual ordering changes.
5. Observe FPS on Android; compare with the previous P1.11 build.

## Validation status
Source files are committed. Godot runtime compilation and Android device validation have not been performed in this environment.
