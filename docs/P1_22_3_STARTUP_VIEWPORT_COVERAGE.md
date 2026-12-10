# P1.22.3 — Startup Viewport Coverage

## Problem
The first in-game frame could be presented while the initial viewport chunks were still waiting in the frame-budgeted streaming queue. Fast camera movement could also expose newly visible chunks before the queue completed them.

## Changes
- Track `_viewport_chunks` separately from `_visible_chunks`.
- Use `_viewport_chunks` for visible-first queue priority; use the full wanted window (including preload ring) for conservative draw coverage.
- Build the initial viewport chunk set synchronously in `set_camera()` after the first refresh, before the scene presents its first frame.
- Keep preload-ring construction asynchronous and frame-budgeted.
- Update the test HUD marker to P1.22.3.

## Validation
Source changes were committed to the default branch. Godot editor import, runtime launch, and Android device testing have not been performed in this environment. Verify startup hitch duration, all four viewport corners, fast panning, and the 30 FPS target on device.
