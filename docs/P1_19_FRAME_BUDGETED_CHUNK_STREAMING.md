# P1.19 — Frame-Budgeted Chunk Streaming

## Goal
Reduce frame-time spikes while the camera moves and new terrain chunks enter the active range. The existing 30 FPS cap remains unchanged.

## Changes
- Limit chunk creation to at most 2 chunks in one frame.
- Use a 7,000-microsecond scheduling budget between chunk builds.
- Always permit the first queued chunk to start, preventing the time budget from starving the queue.
- Replace repeated Array.pop_front() calls with a queue-head index, avoiding repeated front-removal shifts.
- Reset the queue head whenever the wanted chunk range is rebuilt and when the queue is fully consumed.
- Preserve visible-chunk priority, preload-ring behavior, chunk pooling, precise visibility culling, and the 220 × 220 map.

## Important behavior
The budget is checked between chunk builds. A single chunk build is not interrupted midway, so one unusually expensive chunk can still exceed the 7 ms target. The limit controls how many additional chunk builds are started in the same frame; it is not a hard guarantee that every frame completes within 7 ms.

## Device test checklist
1. Launch Single Player and confirm the map still fills in.
2. Pan slowly across chunk boundaries and watch for blank gaps.
3. Pan quickly across the map and check for visible loading stalls.
4. Confirm the HUD says P1.19 and FPS remains capped at 30.
5. Check that the map edges and tall tree sprites remain visible.

## Validation status
Source changes are committed. Godot editor import, runtime testing, and Android profiling have not been run in this environment. Device testing is required before marking P1.19 validated.
