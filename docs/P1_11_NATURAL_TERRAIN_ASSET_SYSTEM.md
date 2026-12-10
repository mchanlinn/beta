# P1.11 — Natural Terrain Asset System

## Goal
Introduce a data-driven set of lightweight natural environment props for the terrain-only river-valley test map.

## Asset catalog
The asset catalog lives in `data/environment_assets.json` and is loaded by `DataRegistry`.

Forest distribution:
- Broadleaf trees: 43%
- Conifer trees: 29%
- Shrubs: 16%
- Berry bushes: 8%
- Grass tufts: 4%

Mountain distribution:
- Rock outcrops: 58%
- Boulder clusters: 20%
- Mountain grass: 22%

Grassland distribution:
- Grass tufts: 7%
- Small shrubs: 2%
- Remaining ground remains clear for future unit movement and buildings.

## Rendering
- All props are built from simple 2D polygons and batched into the existing per-chunk ArrayMesh.
- No per-prop Node2D instances or external image files are introduced.
- Placement is deterministic from tile coordinates, so chunk recycling and reloads retain the same layout.
- Existing 220 × 220 map, rivers, terrain elevation, shore detail, chunk streaming, and 30 FPS cap remain unchanged.

## Test checklist
1. Forests should show a mixture of broadleaf and conifer silhouettes, not one repeated tree shape.
2. Shrubs and berry bushes should add low foliage variation.
3. Mountain areas should contain mixed rock outcrops and boulder clusters.
4. Grassland should remain mostly open with sparse tufts.
5. Pan across chunk boundaries and verify props do not pop into different positions.
6. Observe mobile FPS and memory use.

## Scope and validation
These are procedural placeholder illustrations, not final hand-painted sprite assets. The catalog makes distribution data-driven; visual art quality can be upgraded later by replacing the polygon renderers with sprite atlases without changing terrain placement rules.

Source files are committed. Godot runtime compilation and Android device validation have not been performed in this environment.
