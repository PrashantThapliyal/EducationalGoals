---
name: game-test-compatibility
description: Compatibility tests for the Godot game - browsers, phones, touch, screen shapes, graphics drivers and engine versions. Use before a release, after changing shaders, input or the interface, or when it works on one device and not on another.
---

# Compatibility testing

| What | How |
| --- | --- |
| Browser graphics | Run the tour with `--rendering-driver opengl3_angle` (OpenGL ES 3.0, close to WebGL 2). Look for shader errors, then at the pictures |
| Real browser | `tools/build_web.sh /path/to/godot`, serve `build/site`, then play the opening in Chrome, Safari and Firefox. Needs export templates |
| Touch | Everything must work by tapping and dragging, with no hover, right click or keys. Buttons at least 44 points across |
| Screen shapes | 1280x720, 1024x768 (tablet), 2400x1080 (long phone): use `--resolution` and check that nothing is cut off |
| Keyboard | WASD by position, so that other layouts work; arrow keys, E, M, Space and Esc |
| Engine | Open and run `tests/all.sh` with the version the project names in `project.godot` |

## Rules

1. The project uses the Compatibility renderer. Do not use anything that only works in Forward+, and do not read the depth or screen texture.
2. An emulated driver is not a browser and a resized window is not a phone. Say which of these were really tried.
3. Get the person's yes before downloading export templates, a browser or an SDK.
