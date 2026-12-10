# P1.17 — Preload Chunk Visibility Culling

## Goal
Reduce unnecessary rendering work from chunks that are loaded ahead of the camera but are not currently visible.

## Changes
- Track the current visible chunk range separately from the visible-plus-preload range.
- Keep preload chunks resident in the chunk pool/active set, but set them invisible until they enter the camera view.
- Update visibility when the camera crosses chunk boundaries.
- Newly created or recycled chunks use the latest visibility state.
- Continue recycling chunks outside the visible-plus-preload range.
- Preserve the 16 × 16 chunk size, one-chunk preload ring, three-chunk creation budget per frame, 220 × 220 map and 30 FPS target.

## Expected Effect
Preload chunks remain ready for nearby camera movement without drawing their terrain meshes and sprite props off-screen. This reduces off-screen draw work; it does not change the terrain generation algorithm or guarantee faster initial chunk construction.

## Test
1. Import the latest project in Godot 4.7.
2. Enter Single Player and check that no blank gaps appear in the visible map.
3. Pan slowly across chunk boundaries; preload chunks should appear as they enter the view.
4. Pan back and forth and check for flicker, disappearing chunks or stale visibility.
5. Compare FPS and camera movement smoothness with P1.16 on the same Android device.

## Validation
Source and HUD updates are committed. Godot runtime import and Android profiling have not been performed here.
