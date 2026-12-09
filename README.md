# BURMA: LAST KINGS
Historical real-time strategy game built with Godot 4.

## Current development stage
- P0 — Foundation and data architecture.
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
P0 is the foundation only. Terrain, camera, movement, economy simulation, construction, combat and AI are added in later milestones.
