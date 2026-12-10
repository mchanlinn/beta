# P2.12 — Unit Combat Stats Foundation

## Scope
This stage defines a data-driven combat profile for every unit. It does not yet issue attacks or apply combat damage automatically.

## Combat data
- `attack_damage`: base damage per successful attack.
- `attack_range_tiles`: attack range measured in map tiles.
- `attack_cooldown`: minimum interval between attacks, in seconds.
- `attack_type`: `melee`, `ranged`, `siege`, `fire`, or `none`.
- `armor`: base armor value for later damage mitigation.
- `max_health`: health capacity carried forward from P2.11.

Workers and transport boats have no attack profile. Combat unit values are initial balancing placeholders, not final balance.

## UnitActor API
- `can_attack()`
- `get_attack_damage()`
- `get_attack_range_tiles()`
- `get_attack_cooldown()`
- `get_attack_type()`
- `get_armor()`
- `get_combat_profile()`

## Manual validation
1. Open the project in Godot 4.x and run World Test.
2. Confirm the Worker still selects, moves, stops, and displays its health bar.
3. In a temporary script or debugger, inspect the Worker profile: `can_attack == false`, damage and range are zero.
4. Instantiate a combat unit and confirm its profile is loaded from `data/units.json`.

## Not included
- Attack orders, target selection, hostility/faction rules.
- Attack animation, projectiles, cooldown timers, damage application.
- Armor mitigation formula or unit balance finalization.

Godot import and Android runtime validation are still required.
