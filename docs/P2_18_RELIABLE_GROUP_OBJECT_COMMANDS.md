# P2.18 — Reliable Group Object Commands

## Goal
Make a selected group approach a tapped tree, rock, or other environment obstacle without every unit attempting to occupy the same adjacent tile.

## Changes
- Group object commands are dispatched to every living selected unit.
- The object tile is temporarily marked solid during route planning, including objects located on otherwise walkable terrain.
- Each unit receives a distinct reachable adjacent destination.
- Existing living units reserve their current tiles; each newly assigned approach tile is also reserved for the rest of the group.
- Route length is prioritized, then physical proximity to the tapped object.
- The original pathfinder solidity state is restored after the group order is planned.
- Single-unit object commands use the same dispatch path, keeping behavior consistent.

## Test on Android
1. Select two or more Myanmar units using long-press and drag.
2. Tap the center of a rock or tree.
3. Confirm each selected unit starts moving.
4. Confirm units approach from separate adjacent tiles rather than stacking on one tile.
5. Press STOP and confirm every selected unit stops.
6. Repeat with a single selected unit to confirm the original adjacent approach behavior remains.

## Validation
Source committed to GitHub. Godot parser/import and Android runtime validation have not been performed in this environment.
