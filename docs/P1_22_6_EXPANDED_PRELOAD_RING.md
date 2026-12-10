# P1.22.6 — Expanded Chunk Preload Ring

## Change
- Increase PRELOAD_RING from 1 to 2 chunks around the viewport.
- Keep visible viewport chunks at the front of the pending queue.
- Keep the 7 ms inter-build scheduling budget.
- Keep the maximum of two chunk builds per frame.
- Keep the 30 FPS cap and existing terrain rendering.

## Purpose
Provide a wider reserve of already-built chunks around the camera so fast panning is less likely to expose a region before its chunk is ready.

## Trade-off
More surrounding chunks may be built and retained, increasing memory use and background loading work. The per-frame chunk build budget is unchanged.

## Validation
Source-level change only. Test on the Android device with both slow and fast panning. Compare FPS and whether black gaps remain. If FPS drops materially, revert PRELOAD_RING to 1 and investigate predictive loading or camera movement pacing instead.
