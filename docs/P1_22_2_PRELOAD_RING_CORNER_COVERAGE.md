# P1.22.2 — Preload Ring Corner Coverage

## Problem
Black gaps remained at the four viewport corners during fast camera movement after the conservative inverse-projection visibility change.

## Change
The chunk manager now marks every chunk in the wanted window as visible, including the existing one-chunk preload ring. Previously, preload chunks were loaded ahead of the camera but hidden until their chunk coordinates entered the narrower visible rectangle.

This deliberately favors continuous terrain coverage over strict edge culling. Chunks outside the wanted window are still recycled, and the existing frame-budgeted queue, two-chunk maximum, 7 ms scheduling budget, and 30 FPS target are unchanged.

## Expected effect
Already-loaded neighboring chunks can cover edge pixels and tall sprite overhangs while the camera moves, reducing the chance of black gaps at viewport corners.

## Validation
Source-level change only. Godot editor import, runtime testing, and Android device profiling have not been performed in this environment. Verify all four corners while rapidly dragging and zooming. Watch active chunk count and FPS because the preload ring is now rendered rather than hidden.
