# BURMA: LAST KINGS
Historical real-time strategy game built with Godot 4.

## Current development stage
- P0 — Foundation and data architecture (complete).
- P1 — Isometric terrain, chunk streaming, batched rendering, terrain data, mobile baseline and environment props (implementation in progress).
- Active playable civilization: Myanmar.
- Planned civilizations: Japan and Rome (data-ready, gameplay locked).
- Economy: Gold only.
- Camera/map target: isometric, 220 × 220 tiles.

## Open
1. Install Godot 4.7 or a compatible Godot 4 release.
2. Import this repository's `project.godot`.
3. Run the project.

## Project rules
- Shared unit and building definitions across all civilizations.
- Civilization-specific visual identity and balance data.
- Worker is trained at the Royal Palace; a worker is consumed when a construction job completes.
- No Food, Wood, or Stone resources.
- Do not commit Godot's generated `.godot/` cache.

## Development
Select Single Player from the main menu to open the 220 × 220 isometric terrain test. Drag to pan; use the mouse wheel or mobile pinch gesture to zoom. Terrain types include grass, water, forest and mountain. Forest and mountain chunks generate deterministic natural props rendered from a shared SVG sprite atlas, with isometric painter ordering and ground shadows. Terrain overrides can be saved locally; unit movement, minimap and combat remain future stages.

### P1.5 mobile baseline
The project defaults to a 30 FPS cap. The world test HUD displays measured FPS and active chunk count. Terrain tiles receive deterministic color variation without adding textures or draw calls. See [P1.5 test notes](docs/P1_5_MOBILE_PERFORMANCE.md) and [P1.6 environment-object notes](docs/P1_6_MAP_ENVIRONMENT_OBJECTS.md). Godot runtime and Android device validation are still required.


### P1.14 scenario generation optimization
The 220 × 220 scenario map now starts as grass and paints rivers, biome ellipses and paths only inside their bounded regions. This replaces the previous full-map per-tile distance checks against every river/path segment and biome center, while preserving terrain priority (water, mountain, forest, dirt, grass). The terrain appearance and natural sprite detail system are retained. The optimization is intended to reduce synchronous map setup time; actual Android startup-time improvement still needs device testing.


### P1.21 dynamic visible-chunk priority
When the exact visible chunk set changes without changing the coarse wanted range, the unprocessed queue is reprioritized so newly visible chunks are built before preload-only chunks. Stale queue entries are discarded; the existing per-frame build budget and 30 FPS cap remain unchanged. See [P1.21 notes](docs/P1_21_DYNAMIC_VISIBLE_CHUNK_PRIORITY.md). Godot runtime and Android device validation are still required.


### P1.22 chunk streaming telemetry
The world-test HUD now reports active and pending chunk counts, chunk-manager build time per frame, and the most recent chunk configure/attach duration. These measurements help diagnose loading hitches on Android; they are script-side timings and do not include deferred GPU rendering. See [P1.22 notes](docs/P1_22_CHUNK_STREAMING_TELEMETRY.md).


### P1.22.1 isometric corner visibility hotfix
Fast panning exposed black gaps at viewport corners. Visibility now uses a conservative inverse-projected tile/chunk rectangle rather than strict projected chunk-AABB intersection, preferring a few extra edge chunks over false-negative culling. See [P1.22.1 notes](docs/P1_22_1_ISOMETRIC_CORNER_VISIBILITY_HOTFIX.md).

### P1.22.2 preload-ring corner coverage
The complete wanted chunk window, including the one-chunk preload ring, is now rendered instead of hiding preload chunks until they enter the narrower viewport rectangle. This trades modest extra overdraw for safer edge coverage during fast panning. See [P1.22.2 notes](docs/P1_22_2_PRELOAD_RING_CORNER_COVERAGE.md).

### P1.22.4 frame-budget tuning
Chunk streaming's inter-build scheduling budget is raised from 7 ms to 18 ms while retaining a maximum of two chunk builds per frame and the 30 FPS cap. This allows a second chunk to be scheduled when the first takes around 11–12 ms, improving catch-up throughput during panning at the cost of potentially higher frame time. See [P1.22.4 notes](docs/P1_22_4_FRAME_BUDGET_TUNING.md). Runtime and Android profiling are still required.

### P1.22.5 per-chunk terrain color cache
Terrain hex colors are parsed once per chunk and reused for tile color variation, avoiding repeated string-to-Color conversion during mesh generation. Chunk streaming remains at a 7 ms scheduling budget and two chunks per frame. See [P1.22.5 notes](docs/P1_22_5_TERRAIN_COLOR_CACHE.md). Android profiling is still required.

### P1.22.6 expanded preload ring
The chunk preload ring is increased from one to two chunks around the viewport to provide more ready terrain during fast panning. The 7 ms scheduling budget, two-chunk-per-frame cap, and 30 FPS target remain unchanged. See [P1.22.6 notes](docs/P1_22_6_EXPANDED_PRELOAD_RING.md). Android validation is required.

### P2.1 unit actor foundation
Added a reusable UnitActor scene/script that reads existing unit definitions from DataRegistry, stores civilization identity and world position, exposes selection/alive state, and draws a temporary low-cost placeholder marker. Unit spawning, touch selection, movement, and combat are not included yet. See [P2.1 notes](docs/P2_1_UNIT_ACTOR_FOUNDATION.md). Godot and Android validation are still required.

## P2.2 — Unit Spawn & Touch Selection

- Spawns a test Myanmar Worker at the map center and supports tap/click selection with a visible selection ring.
- Empty-ground tap clears selection; camera pan and zoom gestures remain available.
- Details: `docs/P2_2_UNIT_SPAWN_AND_TOUCH_SELECTION.md`.

## P2.3 — Unit Movement & Pathfinding

- Selected Worker moves to a tapped walkable tile using AStarGrid2D; water and mountains block routes, and terrain movement multipliers affect speed.
- Details: `docs/P2_3_UNIT_MOVEMENT_AND_PATHFINDING.md`.


## P2.4 — Unit Facing & Walk Animation

- The placeholder Worker turns toward its movement direction and uses a low-cost procedural walk bob. The ground shadow and selection ring remain aligned to the ground. This is a temporary animation foundation; directional sprites and full character animation are future work.
- Details: `docs/P2_4_UNIT_FACING_AND_WALK_ANIMATION.md`.


## P2.5 — Terrain Obstacle Pathing

- Rock outcrops and boulder-cluster tiles block Worker routes; open hills and forest remain traversable, while water remains blocked. Mountain traversal uses a reduced movement speed. Obstacle placement and pathfinding share the same deterministic tile hash.
- Details: `docs/P2_5_TERRAIN_OBSTACLE_PATHING.md`.


## P2.6 — Dynamic Terrain & Pathfinding Sync

- Runtime terrain changes update AStarGrid2D immediately. Units stop if a newly blocked tile intersects their current position or remaining route; units can still path out from a tile that became blocked beneath them.
- Details: `docs/P2_6_DYNAMIC_TERRAIN_PATHFINDING_SYNC.md`.


## P2.7 — Move to Adjacent Tile

- Tapping a blocked terrain tile marks it as an interaction target. With a Worker selected, the pathfinder chooses the shortest reachable walkable neighboring tile and stops there instead of attempting to enter the obstacle. The same helper is intended for future walls and buildings.
- Details: `docs/P2_7_ADJACENT_TILE_MOVEMENT.md`.


## P2.8 — Environment Object Tap Selection

- Environment sprite records now carry their tile and asset identity and can be hit-tested using the rendered sprite bounds.
- Tapping a visible tree, conifer, shrub, berry bush, rock, or boulder cluster selects its tile target; the front-most sprite in a chunk wins when sprite bounds overlap.
- With a Worker selected, the object tile is temporarily blocked for the path query and the Worker routes to the nearest reachable adjacent tile. The tile's original terrain walkability is restored immediately after the query.
- No physics bodies or per-object scene nodes are added; hit testing runs only on tap.
- Details: `docs/P2_8_ENVIRONMENT_OBJECT_TAP_SELECTION.md`. Godot import and Android runtime validation are still required.


## P2.9 — Unit Command Feedback

- Every successful Worker move order displays a ground destination marker: green for walkable movement destinations and gold for blocked terrain/environment-object targets.
- The marker follows the latest move order and clears when the selected unit reaches its destination or stops moving.
- The existing adjacent-tile obstacle movement rule is preserved. Details: `docs/P2_9_UNIT_COMMAND_FEEDBACK.md`. Godot and Android runtime validation are required.


## P2.10 — Unit Stop Command

- Adds a large mobile-friendly STOP button at the bottom-right of the HUD while a unit is selected.
- Pressing STOP immediately clears the selected unit's remaining movement path and hides its destination marker without deselecting it.
- Touches on the STOP button are excluded from world selection and camera gestures.
- Details: `docs/P2_10_UNIT_STOP_COMMAND.md`. Godot and Android runtime validation are required.


## P2.11 — Unit Health & Damage Foundation

- Unit definitions now expose a configurable `max_health` value (initial baseline: 100 for every unit; balance tuning is intentionally deferred).
- UnitActor tracks current and maximum health and provides `apply_damage()`, `heal()`, `set_health()`, and health query methods.
- Health changes emit `health_changed`; reaching zero stops movement, hides the actor, and emits `died`.
- Selected units show a compact health bar; damaged units keep the bar visible until healed.
- This stage adds no attack commands, weapons, target acquisition, or combat AI. See `docs/P2_11_UNIT_HEALTH_DAMAGE_FOUNDATION.md`. Godot and Android runtime validation are required.


## P2.12 — Unit Combat Stats Foundation

- All unit definitions now include a data-driven combat profile: base damage, range in map tiles, cooldown in seconds, attack type, and armor.
- Worker and Transport Boat are explicitly non-attacking; combat units receive initial placeholder values for future balance tuning.
- UnitActor exposes combat-profile getters and `can_attack()`; no attack execution or automatic damage is added in this stage.
- Details: `docs/P2_12_UNIT_COMBAT_STATS_FOUNDATION.md`. Godot and Android runtime validation are required.


## P2.13 — Basic Unit Combat Loop

- Keeps the Myanmar Worker for movement tests and adds a separate allied Myanmar Swordsman as the combat test actor, plus an opposing Roman Swordsman.
- Select the Myanmar Swordsman, then tap the red enemy Swordsman to assign an attack target, including when the enemy is outside attack range.
- The selected Swordsman automatically moves toward a reachable tile inside attack range, then attacks on its configured cooldown.
- Damage uses the attacker's data-driven damage minus the target's armor (minimum 1); target health bars update through UnitActor.
- Combat pursuit tracks the enemy's current tile: when the target moves into another tile, the attacker cancels its stale route and calculates a new approach path. When the attacker reaches attack range, it stops moving before applying attacks.
- This remains a single selected-attacker / single-target test loop; group orders, target prioritization, projectile visuals, attack animations, combat sound, and full faction/team rules remain deferred. See `docs/P2_13_BASIC_UNIT_COMBAT_LOOP.md` and `docs/P2_14_DYNAMIC_COMBAT_PURSUIT.md`. Godot and Android runtime validation are required.


## P2.15 — RTS Unit Selection

- Double tap/click a friendly unit to select all visible living units of the same civilization and type.
- Long-press (350 ms) and drag to select a group with a visible selection rectangle.
- Selected groups can move to a shared destination; STOP halts all selected units.
- Enemy taps assign an attack order to the lead selected combat unit. Multi-unit focus fire and formation spacing are deferred.
- Existing camera pan, pinch zoom, environment-object tapping, and combat pursuit are retained.
- Details: `docs/P2_15_RTS_UNIT_SELECTION.md`. Godot import and Android touch validation are required.

## P2.16 — Group Formation Movement

- Group movement now assigns deterministic, staggered tile slots around the tapped destination instead of sending every selected unit to the exact same point.
- The lead unit receives the center slot; additional units spread to nearby slots. If a slot is outside the map or blocked by terrain, that unit falls back to the requested destination and uses the existing obstacle-adjacent pathing rules.
- Single-unit movement and group STOP behavior are unchanged.
- Environment-object orders continue to use the existing adjacent-tile interaction logic; formation around walls/objects is deferred.
- Details: `docs/P2_16_GROUP_FORMATION_MOVEMENT.md`. Godot and Android runtime validation are required.

## P2.17 — Collision-Aware Formation Slots

- Group movement now searches outward from the requested destination for reachable, walkable, unreserved tile slots.
- Each selected unit receives a unique destination tile; slots occupied by non-selected living units are reserved as well.
- If the preferred nearby slot is blocked or unreachable, the search checks farther tiles within a compact radius instead of sending multiple units to the same fallback tile.
- If no valid slot is found for a unit, that unit is not given a duplicate destination.
- Details: `docs/P2_17_COLLISION_AWARE_FORMATION_SLOTS.md`. Godot and Android runtime validation are required.

## P2.18 — Reliable Group Object Commands

- Group orders to tapped trees, rocks, and other environment objects now assign each living selected unit a different reachable adjacent tile instead of sending the whole group to one approach tile.
- Current unit positions and already assigned approach tiles are reserved to reduce destination conflicts.
- The object tile is temporarily blocked during path planning, then its original pathfinder state is restored.
- Single-unit object orders use the same dispatch path, preserving adjacent-object movement.
- Details: `docs/P2_18_RELIABLE_GROUP_OBJECT_COMMANDS.md`. Godot and Android runtime validation are required.
