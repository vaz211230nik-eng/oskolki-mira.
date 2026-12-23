# Осколки мира — Unreal Engine prototype

Active migration branch: `unreal-prototype`.

This branch contains the initial Unreal Engine 5 C++ foundation:
- orbit/pan/zoom camera pawn;
- touch gesture handling in the player controller;
- building placement preview/rotation/confirm/cancel API;
- timed production and shared resource collection for sawmills, quarries and farms;
- compact top resource HUD;
- procedural multi-island greybox world;
- Android-oriented renderer defaults.

## Important status
This is an early source prototype, not a finished playable build. It still needs an Unreal Editor-generated map, Blueprint building variants, art assets, UI controls wired to the placement API, save/quest systems, and an Android package test. The Godot game on `main` remains intact as a fallback.

See:
- `UNREAL_MIGRATION.md` — design and systems roadmap.
- `CONTENT_PIPELINE.md` — editor setup and content steps.

Open `OskolkiMira.uproject` in Unreal Engine 5.4+ and generate project files when prompted. Build the Editor target before creating the first map.
