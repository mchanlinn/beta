# P0 — Foundation

## Decisions locked
- Gold is the only resource.
- Myanmar, Japan and Rome share the same unit and building roster.
- Myanmar is enabled for the first gameplay implementation; Japan and Rome remain data-defined but locked.
- Worker is trained at the Royal Palace. A worker assigned to construction is consumed when that construction completes.
- Archer is one unit type.
- The current shared roster contains 12 unit types and 8 building types.

## Runtime responsibilities
- `GameState`: current session values and signals (gold and active civilization).
- `DataRegistry`: reads and validates static JSON definitions.
- `data/*.json`: balance/configuration definitions only; no scene logic.

## P0 acceptance checks
1. Project opens in Godot 4 without missing autoload scripts.
2. Main menu scene loads.
3. DataRegistry reads all four JSON documents.
4. GameState starts with 500 Gold and Myanmar selected.
5. Gold spending rejects insufficient funds and never allows a negative balance.

## Not in P0
Terrain generation, isometric camera, unit movement, mining simulation, construction placement, combat, AI, naval movement and save/load.
