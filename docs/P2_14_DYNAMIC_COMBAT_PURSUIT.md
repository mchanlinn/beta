# P2.14 — Dynamic Combat Pursuit

## Included
- The attacker stores the target's last pursued map tile.
- When the target moves into a different tile, the attacker cancels the stale movement route and calculates a new path to a reachable tile within attack range.
- When the attacker enters attack range, it stops any remaining approach movement before attacking.
- If the target dies or the combat order becomes invalid, the pursuit movement is stopped.
- A new attack command still overrides the previous rally or movement route immediately.

## Controls
1. Start Single Player.
2. Select the Myanmar Swordsman.
3. Tap the red Roman Swordsman to start an attack.
4. When testing against a moving target, observe the Myanmar Swordsman update its approach route as the target changes tiles.
5. When inside attack range, the Myanmar Swordsman should stop and attack.

## Scope
This stage improves the existing single-attacker / single-target test combat loop. It does not add group attack-move, target prioritization, projectiles, attack animations, combat audio, or final balance.

## Validation
Source changes are committed to GitHub. Godot editor parsing and Android runtime testing have not been run in this environment.