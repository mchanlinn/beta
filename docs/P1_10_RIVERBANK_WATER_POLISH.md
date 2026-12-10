# P1.10 — Riverbank and Water Surface Polish

## Goal
Improve readability of the handcrafted river-valley test map before adding larger art assets.

## Implemented
- Added narrow sand-colored shoreline bands on land tiles adjacent to water.
- Added small, broken pale-blue highlight strokes on water tiles to suggest surface reflections.
- Shore and water detail geometry is batched into chunk meshes/segments; no per-tile scene nodes are created.
- Shoreline neighbor checks are bounded by the map dimensions to avoid false shore bands along the outer map boundary.
- Existing river layout, terrain types, elevation, camera, chunk streaming, and 30 FPS target remain unchanged.

## Scope
This is a lightweight visual pass, not animated water or a textured river shader. It does not add bridges, waterfalls, buildings, or units.

## Test checklist
1. Check that river edges have a visible sandy transition.
2. Check that blue water highlight strokes appear inside river tiles.
3. Confirm no artificial sand border appears along unrelated outer map edges.
4. Pan across chunk boundaries and check for shoreline gaps.
5. Confirm terrain remains readable at normal mobile zoom and observe FPS.

## Validation status
The source update is committed. Godot runtime compilation and Android device testing have not been performed in this environment.
