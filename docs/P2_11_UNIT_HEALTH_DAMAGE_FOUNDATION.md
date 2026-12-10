# P2.11 — Unit Health & Damage Foundation

## Scope
This stage adds the reusable health lifecycle required by future combat systems. It does not implement attacks or combat AI.

## Changes
- Every unit definition has a configurable `max_health` field. All units start at 100 as a neutral baseline; balance values are not finalized.
- UnitActor initializes current health from its data definition.
- `apply_damage(amount)` accepts positive damage and returns the actual health removed.
- `heal(amount)` accepts positive healing and returns the actual health restored.
- `set_health(value)` clamps health to the range 0..max_health.
- Health changes emit `health_changed(current_health, maximum_health)`.
- Reaching zero health stops movement, hides the actor, disables processing, and emits `died`.
- `set_alive(true)` can revive a defeated actor at full health for future reuse/pooling.
- Selected units display a compact health bar. Damaged units keep it visible when deselected.

## Manual validation
1. Import the project in Godot 4.x and run the World Test scene.
2. Select the Worker; confirm a full health bar appears above it.
3. Confirm movement, STOP, terrain interaction, and camera gestures still work.
4. When a combat test harness is added, apply damage and healing through the UnitActor API and verify the bar and death signal.

## Not included
- Attack input or target selection.
- Attack range, cooldown, projectile, or damage types.
- Armor, healing buildings, combat AI, or respawn rules.

Godot editor import and Android runtime tests have not been run as part of this source update.
