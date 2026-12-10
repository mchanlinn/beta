# P1.16 — Chunk Terrain Lookup Cache

## Goal
Reduce repeated TerrainData lookups while a chunk builds its batched meshes, without changing map visuals.

## Changes
- Build a compact per-chunk cache of terrain IDs and elevations.
- Cache includes a one-tile border for shoreline and cliff neighbor checks.
- Resolve terrain display colors from terrain definitions once per chunk.
- Terrain, shoreline, cliff, ground, shadow and natural sprite builders read the chunk cache.
- Preserve map dimensions, sprite atlas, visual detail, painter order and 30 FPS cap.

## Test
1. Import the latest project in Godot 4.7.
2. Enter Single Player and compare loading against P1.15 on the same Android device.
3. Check chunk edges for missing shore strips or cliff faces.
4. Pan around and confirm terrain colors, elevations, shadows and sprites remain unchanged.

## Validation
Source changes are committed. Godot runtime import and Android profiling have not been performed here.
