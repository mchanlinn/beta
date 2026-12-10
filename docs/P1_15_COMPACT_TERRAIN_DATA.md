# P1.15 — Compact Terrain Data

## Goal
Reduce map initialization memory churn and terrain lookup overhead without reducing visible tile detail.

## Changes
- Replace the per-tile String-keyed scenario Dictionary with a flat PackedByteArray.
- Store terrain kinds as compact numeric codes (grass, water, mountain, forest, dirt).
- Keep user-authored terrain overrides as a separate Dictionary so save/load behavior remains unchanged.
- Preserve scenario paint order and all existing terrain visuals, elevation, sprites and chunk rendering.
- Keep the 30 FPS target unchanged.

## Test
1. Import the latest project in Godot 4.7.
2. Select Single Player and compare time-to-map against P1.14 on the same device.
3. Confirm rivers, mountains, forests, dirt paths, elevation and natural sprites are unchanged.
4. Confirm terrain editing/overrides still work if exercised by the current test scene.

## Validation
Source-level changes are committed. Godot import, runtime profiling and Android measurements have not been run in this environment; verify on device before treating the optimization as benchmarked.
