# P2.15 — RTS Unit Selection

## Controls
- Single tap/click selects one friendly unit. If a friendly unit is already selected, tapping an enemy assigns the attack order to the lead selected combat unit.
- Double tap/click a friendly unit selects all visible living friendly units with the same civilization and unit type.
- Long-press for at least 350 ms, then drag to draw a selection rectangle. Releasing selects living units of the same civilization inside the box.
- A selected group can receive a shared move order by tapping walkable ground. STOP halts every currently selected unit.
- Existing one-finger camera pan, two-finger pinch zoom, environment-object taps, and combat pursuit remain in place.

## Current scope
- Group selection visuals are shown by each selected actor's selection ring.
- Group movement currently sends each selected unit toward the same destination tile; formation spacing is not implemented yet.
- When an enemy is tapped, the current combat loop assigns the attack target to the lead selected unit only. Multi-unit focus fire and per-unit combat target tracking are future work.
- Double tap selects same-type units visible in the current viewport, not units elsewhere on the map.

## Validation
Godot 4.7 import and Android touch testing are required. In particular, verify double-tap timing, long-press drag versus camera pan, two-finger pinch, group movement, STOP, and attack targeting on a device.
