# P1.20 — Idle Camera Refresh Skip

## Goal
Avoid repeating chunk visibility calculations on frames where the camera and viewport have not changed. Keep the existing 30 FPS cap and P1.19 frame-budgeted chunk creation.

## Changes
- Cache the camera global position, zoom, global rotation, and viewport size after a successful chunk refresh.
- Skip the refresh function when all cached camera/viewport values are unchanged.
- Force the first refresh after set_camera() by invalidating the snapshot.
- Keep pending chunk creation running every frame, so this optimization does not pause the chunk loading queue.
- Camera movement, pinch zoom, viewport resize, and camera rotation still trigger a fresh visibility calculation.

## Device test checklist
1. Open Single Player and allow all currently requested chunks to load.
2. Leave the camera still and check that the map remains visible and stable.
3. Pan slowly and quickly; verify chunk visibility updates without gaps or flicker.
4. Pinch zoom in and out; verify newly visible chunks load.
5. Rotate/resize the viewport if supported and verify the view refreshes.
6. Confirm FPS remains capped at 30.

## Validation status
The source changes are committed and source-reviewed. Godot editor import, runtime testing, and Android profiling have not been run in this environment.
