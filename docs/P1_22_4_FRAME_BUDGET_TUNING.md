# P1.22.4 — Frame-Budget Tuning Reverted

## Test result
The 18 ms chunk scheduling budget caused mobile performance to drop to approximately 22 FPS during the user's test. The throughput increase was not acceptable.

## Current setting
- Scheduling budget restored to 7 ms.
- Maximum chunk builds per frame remains 2.
- Preload ring remains 1.
- The 30 FPS target remains unchanged.

## Next investigation
Do not raise the frame budget again without profiling. Optimize the cost of an individual chunk build and reduce synchronous work per frame, then test on the Android device.

## Validation
The 7 ms source setting has been restored and committed. Godot editor import and Android retest are still required.
