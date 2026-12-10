# P2.5 — Terrain Obstacle Pathing

## Movement rules
- Water tiles are blocked.
- Mountain/hill terrain is traversable at a reduced movement multiplier (0.65).
- Forest terrain remains traversable at its existing reduced multiplier (0.75).
- Individual rock outcrop and boulder-cluster prop tiles on mountain terrain are blocked.
- Open mountain ground and mountain grass-tuft tiles remain traversable.

## Implementation
- TerrainData builds a 100-entry lookup table once at startup from the same mountain environment-asset weights used by the visual prop generator.
- Walkability uses the same deterministic coordinate hash as map_chunk.gd, so a tile that visibly renders a rock/boulder is the same tile the pathfinder marks as blocked.
- AStarGrid2D continues to build its solid-tile map once at world startup.
- No additional scene nodes or per-frame obstacle scans are introduced.

## Test
1. Select the Worker.
2. Tap a visible rock/boulder tile: no route should be issued through it.
3. Tap open hill ground: the Worker should move across it.
4. Tap forest ground: the Worker should move through it.
5. Tap water: no route should be issued.

## Validation
Source changes are committed. Godot import and Android runtime tests have not been run in this environment.
