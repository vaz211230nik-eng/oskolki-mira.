# Android performance profiles

Version 1.3.0 provides three explicit runtime profiles:

- **Low:** 30 FPS cap, 65% 3D render scale, static low-poly water, no dynamic sun shadows, no fog or glow, reduced non-interactive foliage and simplified collectible visuals.
- **Balanced:** 45 FPS cap, 82% 3D render scale, static water, no dynamic sun shadows or glow, moderate decorative density.
- **High:** 60 FPS cap, native 3D render scale, dynamic sun shadows, fog, glow and animated water shader.

Texture filtering remains a separate setting: linear, linear with mipmaps, or anisotropic filtering with mipmaps. Graphics and tutorial-completion settings are stored separately from game-save data.

Repeated decorative geometry (grass, flowers and construction plot markers) is batched through MultiMesh. Collectible resource nodes and their charges are retained across quality profiles; only their visual detail changes. Production, visual animation and resource-restoration checks run at reduced intervals, and the building simulation pauses with the game. Camera transforms are cached while camera position and orbit values remain unchanged.

The FPS cap is a ceiling, not a performance guarantee. Measure frame pacing, sustained FPS, temperature, memory use and loading time on physical Android devices. Automated CI validates parsing, runtime startup, release metadata and APK export; it is not a hardware benchmark.
