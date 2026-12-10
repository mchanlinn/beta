# P2.2 — Unit Spawn and Touch Selection

## Scope
- The world test scene spawns one Myanmar Worker at the center tile (110, 110).
- Unit identity and display data are loaded through the existing UnitActor and DataRegistry path.
- A short tap/click selects the nearest living unit within the configured world-space hit radius.
- Tapping empty terrain clears the current selection.
- A selected unit displays its selection ring.
- Camera drag, pinch zoom, and mouse-wheel zoom remain enabled.

## Input behavior
- Android: tap a unit to select; drag to pan; two-finger pinch to zoom.
- Desktop: left-click a unit to select; drag to pan; mouse wheel to zoom.

## Not included
- Unit movement, pathfinding, attack, health, production UI, multi-select, and final civilization-specific art.
- This is a one-worker integration test, not the full unit roster.

## Validation
The repository source was updated, but a Godot editor import and Android runtime test have not been run in this environment. Open the project in Godot and verify the worker appears at map center, selection ring appears on tap, and camera gestures still work.
