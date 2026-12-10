# P2.16 — Group Formation Movement

## Goal
Prevent selected units from stacking on one tile when they receive a shared ground-movement order.

## Behavior
- A group ground-move order assigns a deterministic destination slot to each selected unit.
- The lead unit receives the center destination.
- Other units receive staggered neighboring tile slots.
- Slots are checked against map bounds and terrain solidity. Invalid slots fall back to the requested destination, which is still processed by the existing movement and obstacle pathing system.
- Single-unit orders are unchanged.
- STOP still halts all selected units.
- Environment-object orders retain adjacent-tile movement and are not yet arranged into a formation.

## Validation checklist
1. Select multiple friendly units with a long-press drag.
2. Tap an open walkable area.
3. Confirm the units move toward nearby but distinct destination tiles rather than stacking together.
4. Repeat near forest/mountain terrain and confirm blocked slots fall back safely.
5. Press STOP and confirm all selected units stop.

## Scope
This stage adds destination spacing only. It does not implement collision avoidance, dynamic formation reshaping, multi-unit focus fire, or formations around buildings and environment objects.

Godot import and Android runtime validation are required; this source change has not been executed in the Godot runtime here.
