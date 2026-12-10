# P2.13 — Basic Unit Combat Loop

## Included
- Temporary Roman Swordsman test target spawned five tile-coordinates from the Myanmar Worker.
- Tap-select the Worker, then tap the opposing red Swordsman to assign an attack target.
- The selected unit checks tile-based attack range and applies damage on its configured cooldown.
- Applied damage is calculated as max(attacker damage - target armor, 1).
- Existing health bars show target damage; dead targets are hidden by UnitActor.

## Controls
1. Start Single Player.
2. Tap the Myanmar Worker.
3. Tap the red Roman Swordsman.
4. Keep both units in attack range and observe the enemy health bar decrease.
5. Select another location or unit to cancel the current attack target.

## Not included
- Chase / pursuit movement when the target is out of range.
- Projectile, melee, hit, death or attack animations.
- Audio, combat effects, buildings as targets, naval combat, and full team/faction diplomacy.
- Final combat balance.

## Validation
Source changes are committed to the repository. Godot editor import, GDScript parsing and Android device testing have not been run in this environment; please validate on the target device before moving to the next stage.
