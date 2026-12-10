# P1.22.5 — Per-Chunk Terrain Color Cache

## Change
- Parse terrain definition hex colors once when a chunk's terrain lookup cache is built.
- Reuse cached Color values for every tile in that chunk.
- Preserve terrain IDs, color values, deterministic tile brightness variation, sprite density, and draw order.
- Keep chunk scheduling at a 7 ms inter-build budget and two chunks maximum per frame.

## Expected effect
Avoid repeated hex-string-to-Color parsing for every tile during chunk mesh generation. This is a small CPU-side optimization; it is not expected to eliminate all chunk build cost.

## Validation
Source-level change only. Godot import/runtime and Android profiling have not been performed. Compare FPS, Last chunk ms, and Build ms during the same fast-pan test.
