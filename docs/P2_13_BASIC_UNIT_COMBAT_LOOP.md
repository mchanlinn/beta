# P2.13 — Basic Unit Combat Loop

## Included
- The Myanmar Worker remains available for movement testing.
- A separate Myanmar Swordsman is spawned as the player combat test unit; a Roman Swordsman is the opposing target.
- Tap-select the Myanmar Swordsman, then tap the red Roman Swordsman to assign an attack target even when it is outside attack range.
- The Myanmar Swordsman automatically paths to a reachable tile inside attack range, then applies damage on its configured cooldown.
- Applied damage is calculated as max(attacker damage - target armor, 1).
- Existing health bars show target damage; dead targets are hidden by UnitActor.

## Controls
1. Start Single Player.
2. Tap the Myanmar Swordsman.
3. Tap the red Roman Swordsman.
4. Keep both units in attack range and observe the enemy health bar decrease.
5. Select another location or unit to cancel the current attack target.

## P2.14 pursuit update
- If the enemy moves into a different map tile while being chased, the attacker cancels the outdated route and recalculates its approach path.
- If the attacker enters attack range while still moving, it cancels the remaining movement route and stops to fight.
- If the target dies or the combat order becomes invalid, the active pursuit route is stopped.

## Not included
- Group combat orders, target prioritization, projectile visuals, attack animations, combat sound, and advanced obstacle-aware tactics.
- Projectile, melee, hit, death or attack animations.
- Audio, combat effects, buildings as targets, naval combat, and full team/faction diplomacy.
- Final combat balance.

## Validation
Source changes are committed to the repository. Godot editor import, GDScript parsing and Android device testing have not been run in this environment; please validate on the target device before moving to the next stage.
