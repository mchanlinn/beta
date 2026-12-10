# P2.7 — Move to Adjacent Tile for Blocked Targets

## Behavior
- A tap on a walkable tile issues a normal move order to that tile.
- A tap on a blocked tile is treated as an interaction/move target rather than being discarded.
- The pathfinder checks the eight neighboring tiles around the blocked target and chooses the reachable walkable neighbor with the shortest A* path.
- The unit stops at the selected adjacent tile center. It does not enter or overlap the blocked tile.
- A lightweight ground diamond marks the blocked tile the player tapped.
- If no adjacent walkable tile is reachable, no move order is issued.

## Architecture
- This stage does not yet create independent selectable object actors for every rock, wall, or building.
- The blocked terrain tile itself acts as the target reference.
- The same adjacent-destination helper can later be reused for walls, buildings, resource nodes, and other unmovable objects.
- OccupancyGrid and proper object selection remain separate future systems.

## Test
1. Select the Worker.
2. Tap a visible rock or boulder tile.
3. The target tile should be marked, and the Worker should move to the nearest reachable tile beside it.
4. Tap open ground; the Worker should move onto the tapped tile as before.
5. Tap an obstacle surrounded by blocked terrain; no path should be issued.

## Validation
Source changes are committed. Godot import and Android runtime tests have not been run in this environment.
