# P2.6 — Dynamic Terrain and Pathfinding Sync

## Scope
- The world test connects to TerrainData.tile_changed after the initial pathfinder is built.
- A changed tile immediately updates its AStarGrid2D solid state using the same TerrainData walkability rule as initial map setup.
- If a newly blocked tile is the unit's current tile or appears in its remaining waypoint path, the unit stops rather than continuing through the obstacle.
- If the unit is standing on a tile that has just become blocked, a later move order temporarily permits the start node for path calculation so the unit can leave; the node is restored to solid immediately after the query.
- UnitActor exposes a copy of its remaining path for this check.

## Test hook
TerrainData.set_tile_type(x, y, terrain_id) is the runtime change entry point. For example, changing a walkable tile to "water" should make it solid for future route requests. Changing it back to "grass" should make it traversable again.

## Validation
Source changes are committed. The current world-test scene does not yet include a terrain-editing UI, so runtime changes must be triggered through a script/debug call. Godot import and Android runtime tests have not been run in this environment.
