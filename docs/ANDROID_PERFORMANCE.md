# Android performance profiles

The game exposes three runtime graphics presets:

- **Low:** 70% 3D render scale, simplified static water, no dynamic sun shadows, glow or fog, and reduced decorative vegetation.
- **Balanced:** 85% 3D render scale, no dynamic sun shadows or glow, and moderate decorative density.
- **High:** native 3D render scale, dynamic sun shadows, glow, fog and full decorative density.

Texture filtering is configured separately: linear, linear with mipmaps, or anisotropic filtering with mipmaps. Both settings are stored in the user settings file and remain independent of game-save data.

The low and balanced presets do not remove collectible resource nodes or alter resource availability. The water mesh density and non-interactive vegetation are the main scene-detail controls. Production and building-visual update loops are throttled to reduce per-frame CPU work.

Performance must still be measured on physical Android devices at multiple quality settings. Automated CI validates parsing, runtime startup, release metadata and APK export; it does not replace device profiling or FPS measurements.
