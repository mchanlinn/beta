# P1.22.4 — Frame-Budgeted Chunk Throughput

## Problem
The streaming telemetry showed a recent chunk configure/attach duration of 11.73 ms while the manager's inter-chunk scheduling budget was 7 ms. Because the manager checks the budget before starting a second chunk, a typical first chunk could consume the entire budget and limit streaming to one chunk per frame during a pan.

## Change
- Increase the scheduling budget from 7 ms to 18 ms.
- Keep the hard cap at two chunk builds per frame.
- Keep visible-viewport chunks ahead of preload-only chunks.
- Keep the 30 FPS target unchanged.

The budget is checked between chunk builds. A single chunk can exceed the budget, and two builds can exceed 18 ms in total; the two-chunk hard cap prevents an unbounded loop. This is a throughput trade-off and may increase frame time on slower devices.

## Validation
This is a source-level tuning change. Godot editor import, runtime testing, and Android profiling have not been performed here. Test fast panning while watching FPS, Pending, Build ms, and Last chunk ms. If FPS drops below 30 or input feels less responsive, revert this budget to 7 ms and optimize chunk generation itself.
