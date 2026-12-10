# P2.8 — Environment Object Tap Selection

## Behavior
- Tree, conifer, shrub, rock, berry bush, and boulder sprites receive tap hit-tests using the same destination rectangles used for rendering.
- The hit-test checks sprites in reverse painter order so the front-most overlapping sprite wins.
- The chunk manager searches active visible chunks and returns the object tile and asset ID.
- With no unit selected, tapping an object shows the existing ground target marker.
- With a unit selected, tapping an object temporarily treats its tile as occupied for pathfinding and routes the unit to the nearest reachable adjacent tile. The object tile is restored to its original pathfinding state after the route query.
- Unit selection retains priority when the tap is within the unit hit radius.

## Performance
- No physics bodies, Area2D nodes, or per-object scene nodes are created.
- Hit testing loops only over the sprite records in active visible chunks at the moment of a tap.
- Existing chunk streaming, rendering batches, 7 ms chunk build budget, and 30 FPS cap are unchanged.

## Test
1. Enter the map and tap the visible artwork of a tree or rock (not just its ground tile).
2. With no unit selected, confirm the gold ground marker appears beneath the tapped object.
3. Select the Worker, then tap a tree or rock. Confirm the Worker moves to an adjacent tile and does not enter the object's tile.
4. Tap open ground and confirm normal movement still works.
5. Try overlapping tree sprites; the front-most visible sprite should be selected.

## Validation
Source changes are committed. Godot import and Android runtime tests have not been run in this environment.
