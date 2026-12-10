# P2.4 — Unit Facing Direction and Walk Animation

## Scope
- The temporary Worker marker rotates to face its current movement vector.
- Facing is updated as the actor follows each path waypoint, so turns are reflected naturally.
- A lightweight vertical bob runs only while the actor is moving.
- The ground shadow and selection ring remain unrotated and fixed to the ground plane.
- Animation is drawn procedurally in the existing Node2D actor; no per-frame sprite assets or extra scene nodes are created.

## Controls
- Select the Worker and tap walkable ground to move.
- Issue a new move order in another direction to see the actor turn.
- The actor returns to its idle pose when the path ends or movement is stopped.

## Limits
- This is placeholder procedural animation, not final character art.
- No directional sprite atlas, leg-cycle animation, weapon animation, or civilization-specific unit art yet.

## Validation
Source changes are committed. Godot import and Android runtime validation have not been run in this environment. Check facing changes, idle reset, selection ring alignment, and frame rate on device.
