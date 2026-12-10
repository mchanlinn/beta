# P1.18 — Precise Chunk View Culling

## Goal
Reduce unnecessary rendering from chunks whose coarse tile-coordinate range overlaps the viewport bounds but whose projected world-space bounds do not intersect the camera view.

## Changes
- Compute each candidate chunk's projected world-space bounding rectangle from its four corner tile centers.
- Add vertical padding for tall terrain sprites that extend above their source tile.
- Test the chunk rectangle against the camera's world-space viewport rectangle.
- Re-evaluate visibility as the camera moves, even when the coarse chunk range remains unchanged.
- Keep the existing one-chunk preload ring, chunk pooling, 3-chunks-per-frame creation budget, 220 × 220 map, and 30 FPS target.

## Expected Effect
Fewer off-screen chunks should remain visible, especially near the corners of the viewport. The padded bounds are intentionally conservative to avoid cutting off tall tree sprites. This is a rendering-culling optimization; it does not reduce initial terrain generation or mesh construction cost.

## Test
1. Import the latest project in Godot 4.7.
2. Enter Single Player and inspect all four viewport corners for missing tree tops or clipped terrain.
3. Pan slowly in small increments without crossing a chunk-range boundary; chunks must appear/disappear smoothly.
4. Pan across chunk boundaries and confirm there are no blank gaps or flicker.
5. Compare FPS and camera smoothness with P1.17 on the same Android device.

## Validation
Source and HUD updates are committed. Godot runtime import and Android profiling have not been performed here.
