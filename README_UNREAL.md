# Осколки мира — Unreal Engine prototype

Active migration branch: `unreal-prototype`.

This branch contains the initial Unreal Engine 5 C++ foundation:
- orbit/pan/zoom camera pawn;
- touch gesture handling in the player controller;
- building placement preview/rotation/confirm/cancel API;
- timed production and shared resource collection for sawmills, quarries and farms;
- compact top resource HUD;
- procedural multi-island greybox world with generated sun, ambient light and atmospheric fog;
- Android-oriented renderer defaults;
- editor Python script that creates a starter map and PlayerStart.

## Important status
This is an early source prototype, not a finished playable build. The starter map script has not been executed in Unreal Editor in this environment, and the C++ project has not yet been compiled by UnrealBuildTool. It still needs Blueprint building variants, art assets, UI controls wired to the placement API, save/quest systems, and an Android package test. The Godot game on `main` remains intact as a fallback.

## First editor setup
1. Open `OskolkiMira.uproject` in Unreal Engine 5.4+ and compile the Editor target.
2. Enable **Python Editor Script Plugin** if needed.
3. Run `Scripts/CreatePrototypeMap.py` via **Tools → Execute Python Script**.
4. Open `/Game/Maps/IslandPrototype` and press Play.

See:
- `UNREAL_MIGRATION.md` — design and systems roadmap.
- `CONTENT_PIPELINE.md` — editor setup and content steps.
