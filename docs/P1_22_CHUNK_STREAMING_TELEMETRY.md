# P1.22 — Chunk Streaming Telemetry

## Goal
Expose lightweight runtime measurements for chunk streaming so loading stalls can be diagnosed on the target Android device instead of relying on visual estimates alone.

## HUD measurements
- FPS against the 30 FPS target.
- Number of active chunks.
- Number of chunks still waiting in the pending queue.
- Time spent in the current frame's chunk scheduling/build function, in milliseconds.
- Duration of the most recently configured/attached chunk, in milliseconds.

## Implementation
- The chunk manager records elapsed microseconds around chunk configuration and attachment.
- It tracks pending queue length, per-frame chunk count, and cumulative chunk count internally.
- get_streaming_stats() exposes a small read-only Dictionary snapshot to the world test HUD.
- Existing scheduling policy, 7 ms between-build budget, two-chunk maximum, pooling, and 30 FPS cap remain unchanged.

## How to test
1. Open the 220 × 220 world test and observe the new HUD fields.
2. Leave the camera still until pending chunks reach zero.
3. Pan slowly and compare pending count and last-chunk time.
4. Pan quickly and reverse direction; watch whether pending work rises and then drains.
5. Record FPS, pending count, build ms, and last-chunk ms if a visible hitch occurs.

## Measurement caveat
The frame-build metric measures the chunk manager's synchronous scheduling/configuration work, not the renderer's full GPU cost or deferred draw time. The last-chunk metric covers script-side configure/attachment work. Godot runtime import, device execution, and Android profiling have not been performed in this environment.
