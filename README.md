# BURMA: LAST KINGS
Historical real-time strategy game built with Godot 4.

## Current development stage
- P0 — Foundation and data architecture (complete).
- P1 — Isometric terrain, chunk streaming, batched rendering and terrain data (implementation in progress).
- Active playable civilization: Myanmar.
- Planned civilizations: Japan and Rome (data-ready, gameplay locked).
- Economy: Gold only.
- Camera/map target: isometric, 220 × 220 tiles (implemented in later stages).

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
P0 is the foundation only. Current P1 test: select Single Player from the main menu to open the 220 × 220 isometric terrain test. Drag to pan; use the mouse wheel or mobile pinch gesture to zoom. Terrain types currently include grass, water, forest and mountain. Terrain overrides can be saved locally; unit movement, minimap and combat remain future stages.
