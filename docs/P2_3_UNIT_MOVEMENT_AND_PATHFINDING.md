# P2.3 — Unit Movement and Grid Pathfinding

## Scope
- Keeps the P2.2 single-worker spawn and tap selection.
- After selecting the worker, tap a walkable destination tile to issue a move order.
- Uses AStarGrid2D over the 220 × 220 terrain grid.
- Water and mountain tiles are blocked using TerrainData.is_tile_walkable().
- Diagonal movement is allowed only when obstacles do not block the diagonal transition.
- Each path waypoint is projected through the map's tile_to_world() helper.
- Movement speed is reduced by the destination tile's terrain movement multiplier.

## Controls
- Tap worker: select.
- Tap walkable ground: move selected worker along the calculated route.
- Tap water/mountain or outside the map: no move order.
- Drag/pinch camera controls remain unchanged.

## Limits
- One test worker only.
- No collision avoidance between units, group movement, attack, or dynamic obstacle updates yet.
- The pathfinder grid is built once during world startup from the generated terrain map.

## Validation
Source changes are committed, but Godot import and Android runtime tests have not been run in this environment. Verify worker movement, blocked terrain, and camera gestures on device.
