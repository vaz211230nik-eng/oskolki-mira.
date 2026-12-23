# Осколки мира — Unreal Engine prototype

Active migration branch: `unreal-prototype`.

This branch contains the Unreal Engine 5 C++ prototype foundation:
- orbit/pan/zoom camera pawn;
- one-finger pan and two-finger orbit + pinch zoom handling;
- placement preview with validity feedback, rotation, confirm and cancel;
- in-code mobile HUD with resource strip and working buttons for sawmill, quarry, farm, rotate, confirm and cancel;
- timed production and shared resource collection for the three implemented production buildings;
- procedural multi-island greybox world with directional sun, skylight and atmospheric fog;
- Android-oriented renderer defaults;
- editor Python script that creates the starter map and PlayerStart;
- generated starter map configured as the default editor/game map after the script has created it.

## Current status — not yet build-verified

This is a source prototype, not a finished playable build. No UnrealBuildTool compile, editor launch, Android package, or device test has been completed in this environment. The map asset is generated locally by the editor script and is not committed as a binary `.umap`. The prototype still needs real art assets/materials, economy costs, save/quest systems, device-specific UI/touch validation, and an Android package test. Building placement currently supports three production buildings and does not yet charge resources.

The Godot game on `main` remains intact as a fallback.

## Automated repository preflight

GitHub Actions runs `tools/unreal_preflight.py` on changes to this branch. It checks project metadata, required files, generated-header placement, basic source structure and editor Python syntax. This is a lightweight source check only; it does not compile Unreal C++ or produce an APK.

## First editor setup

1. Open `OskolkiMira.uproject` in Unreal Engine 5.4+ and compile the Editor target.
2. Enable **Python Editor Script Plugin** if needed.
3. Run `Scripts/CreatePrototypeMap.py` via **Tools → Execute Python Script**.
4. Open `/Game/Maps/IslandPrototype` and press Play.
5. Test the bottom HUD buttons: choose a building, move the preview by touch, rotate, then confirm or cancel.

See:
- `UNREAL_MIGRATION.md` — design and systems roadmap.
- `CONTENT_PIPELINE.md` — editor setup and content steps.
