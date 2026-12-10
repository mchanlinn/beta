# P2.10 — Unit Stop Command

## Scope

Add a direct mobile-friendly command to stop the currently selected unit.

## Behavior

- A large STOP button appears at the bottom-right while a unit is selected.
- Pressing STOP calls the unit's existing `stop_moving()` API, clearing its remaining path immediately.
- The unit remains selected; its selection ring remains visible.
- The active destination marker is hidden and the stored obstacle target is reset.
- Touches inside the STOP button bounds are excluded from world tap selection and camera pan handling.
- The button is hidden when no unit is selected.

## Performance

No per-frame path recalculation or new scene nodes are added beyond one HUD Button. The existing 30 FPS target and chunk streaming settings are unchanged.

## Test checklist

1. Tap the Worker to select it; the STOP button should appear at the bottom-right.
2. Tap a walkable tile to make the Worker move; press STOP while it is moving.
3. The Worker should stop immediately and remain selected; the destination marker should disappear.
4. Tap the map after stopping; a new move order should work normally.
5. Deselect the Worker; the STOP button should disappear.
6. Tap and hold the STOP button area; it must not pan the map or issue a world move command.

## Validation status

Source changes are committed to GitHub. Godot editor import, GDScript parsing, and Android runtime behavior still require device testing.
