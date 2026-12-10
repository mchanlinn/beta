# P2.1 — Unit Actor Foundation

## Added
- A reusable UnitActor Node2D script and scene.
- Data-driven unit identity loaded from DataRegistry's existing units.json.
- Civilization identity stored per actor.
- World position supplied through configure().
- Selection state with selected_changed signal.
- Alive/hidden state for future death/removal handling.
- A temporary low-cost placeholder marker and selection ring.

## Scope
This is a foundation only. It does not yet spawn units into the map, process touch selection, move units, or implement combat. Those are separate P2 steps.

## Validation
Source files were committed. Godot editor import, script parsing, and Android runtime tests have not been performed in this environment.
