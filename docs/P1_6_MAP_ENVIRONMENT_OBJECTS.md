# P1.6 — Map Environment Objects

## Scope
- Add lightweight forest tree props and mountain rock props.
- Generate prop geometry deterministically from tile coordinates and terrain type.
- Batch each chunk's props into one ArrayMesh surface; no per-prop nodes or external textures.
- Draw props after terrain and grid so the environment reads clearly.
- Add world-to-tile and tile-to-world helpers for future unit/building placement.
- Keep the existing chunk visibility window, preload ring, pool, and per-frame creation budget.

## Device test checklist
1. Open Single Player and wait for nearby chunks to stream in.
2. Confirm forest areas show small trees and mountain areas show rocks.
3. Pan across chunk boundaries; confirm props stream with their terrain and do not leave gaps.
4. Zoom in/out and confirm props remain aligned to tile centers.
5. Check the P1.5 FPS/active-chunk HUD on the Android target device.

## Implementation notes
Props are generated from deterministic integer coordinate hashes, so the same map seed and terrain data produce the same prop placement. Each chunk uses a separate batched prop mesh instead of creating a Node2D for every tree or rock. The existing chunk streamer remains responsible for loading and recycling visible/preload chunks.

## Validation status
Source changes are committed. Godot parser/runtime and Android device validation have not been performed in this environment. P1.6 should be accepted only after testing the downloaded project.
