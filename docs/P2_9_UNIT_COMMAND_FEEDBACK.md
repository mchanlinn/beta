# P2.9 — Unit Command Feedback

## Scope

Provide immediate visual feedback after issuing a move command to the selected Worker.

## Behavior

- A successful move order to a walkable tile displays a green isometric ground marker at the requested destination.
- A move order targeting blocked terrain or a tappable environment object displays the existing gold obstacle marker.
- A newer move order replaces the previous marker position and marker type.
- The marker is hidden when the selected unit is no longer moving, including after it reaches its destination.
- Existing adjacent-tile movement and partial-path fallback behavior are preserved.

## Performance

The marker remains one lightweight Node2D drawing a single diamond. No per-tile nodes, physics bodies, or continuous path rendering are added.

## Validation status

Source changes are committed to GitHub. Godot editor import, GDScript parsing, and Android runtime behavior must still be tested on-device.

## Test checklist

1. Select the Worker and tap a walkable tile: a green diamond should appear at the destination.
2. Issue another move order: the marker should move to the new destination.
3. Tap a tree or rock: a gold diamond should appear at the object target and the Worker should stop adjacent to it.
4. Wait until movement ends: the marker should disappear.
5. Pan and zoom while the Worker moves: the marker should remain attached to its world tile.
