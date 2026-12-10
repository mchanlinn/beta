# P1.13 — Natural Terrain Sprite Atlas

## Goal
Replace the polygon placeholder props with a shared sprite atlas while retaining the existing tile placement and chunk streaming architecture.

## Added asset
- `assets/terrain/natural_atlas.svg`
- 512 × 256 SVG atlas with eight 128 × 128 cells:
  1. Broadleaf tree
  2. Conifer tree
  3. Shrub
  4. Rock outcrop
  5. Berry bush
  6. Boulder cluster
  7. Grass tuft
  8. Tree stump (reserved for future placement)

## Renderer changes
- `map_chunk.gd` preloads the shared SVG atlas as a Texture2D.
- Terrain JSON distribution continues to select the environment asset type.
- Per-chunk sprite draw records retain deterministic tile positions and the existing diagonal painter order.
- Sprites are drawn directly by the chunk CanvasItem using atlas source regions; no Sprite2D nodes are created.
- Existing terrain meshes, cliff meshes, ground layers, shoreline, and shadow mesh remain in place.
- Sprite sizes are scaled for the current 64 × 32 isometric tile footprint.

## Compatibility note
Godot imports SVG resources as textures. The first import in the editor may require an import scan/reimport. This should be checked on the target Godot 4.7 editor and Android export before treating the atlas path as validated.

## Test checklist
1. Open the project and allow Godot to import `natural_atlas.svg`.
2. Confirm trees, shrubs, berry bushes, rocks, boulders, and grass tufts display as sprites rather than polygon placeholders.
3. Check transparency and atlas cell boundaries for bleeding.
4. Confirm tree bases sit on their terrain tile and shadows remain underneath.
5. Pan across chunk boundaries and confirm sprite ordering remains stable.
6. Observe Android FPS and memory usage.

## Validation status
The atlas SVG and renderer source are committed. Godot editor import, runtime compilation, and Android device validation have not been performed in this environment.
