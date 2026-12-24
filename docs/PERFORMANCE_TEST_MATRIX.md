# Android performance test matrix

For each physical device, record Android version, chipset, RAM, display resolution, graphics preset, texture filter, average FPS, lowest observed FPS, frame-time spikes, device temperature after 10 minutes, memory use and loading time.

Test the same save and camera position in three scenarios: the starting island, the fully developed settlement, and the expanded archipelago. Repeat each scenario on Low, Balanced and High presets. Compare results with the previous build on the same device.

For 1.3.0, check touch camera movement, pinch zoom, resource taps, catalog scrolling and building placement while the scene contains many buildings. Record whether any pauses occur when opening and closing menus, entering construction mode, and collecting resources.

The built-in FPS limits (30/45/60) are maximum caps, not guaranteed frame rates. The automated build is a correctness gate, not a performance benchmark. Do not describe a preset as a guaranteed FPS target until measured on representative hardware.
