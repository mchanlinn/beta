# P1.21 — Dynamic Visible-Chunk Priority

## Goal
Keep chunks that have just entered the camera viewport ahead of older preload work, even when the camera moves without crossing the coarse visible chunk-range boundary.

## Changes
- Track the previous exact visible-chunk set.
- When that set changes but the coarse wanted range does not, rebuild only the unprocessed pending queue.
- Put currently visible chunks first, then preload-only chunks; sort each group by distance to the camera.
- Drop stale pending entries that are no longer wanted or have already become active.
- Preserve the existing frame budget, maximum chunks per frame, chunk pool, and idle-camera refresh skip.

## Test checklist
1. Start the 220 × 220 map and pan slowly across a chunk boundary.
2. Pan within the same coarse chunk range and watch whether newly visible terrain appears ahead of distant preload chunks.
3. Pan quickly, reverse direction, and confirm the pending queue does not leave visible terrain waiting behind preload work.
4. Confirm there are no blank chunk gaps, flicker, or camera-edge clipping and that the 30 FPS cap remains active.

## Validation status
Source changes are committed to GitHub. Godot editor import, runtime execution, and Android profiling have not been run in this environment; validate on the target device before treating performance as measured.
