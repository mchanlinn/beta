# P2.17 — Collision-Aware Formation Slots

## Goal
Ensure a selected group does not receive duplicate destinations when the preferred formation tile is blocked.

## Behavior
- Group movement searches a compact square around the requested tile, starting at radius zero and expanding up to three tiles.
- A candidate must be inside the map, walkable, not reserved, and reachable by the unit's current path.
- A candidate already occupied by a non-selected living unit is reserved.
- Once a slot is assigned, it is reserved for the remaining selected units.
- If no reachable slot is available, that unit is left without a new order rather than being sent to a duplicate destination.
- Existing single-unit movement, terrain obstacle handling, and STOP behavior remain in place.

## Validation checklist
1. Select two or more friendly units.
2. Give a move order on open terrain and confirm they stop on distinct tiles.
3. Repeat with the target near rocks, trees, or other blocked tiles.
4. Confirm the group does not collapse onto one fallback tile.
5. Confirm a non-selected unit's occupied tile is not assigned as a destination.
6. Press STOP and confirm all selected units stop.

## Scope
This assigns unique destination tiles; it does not yet implement physical unit-to-unit collision avoidance while travelling, dynamic re-formation, or formations around object interaction targets.

Godot import and Android runtime validation are required. This source change has not been executed in the Godot runtime here.
