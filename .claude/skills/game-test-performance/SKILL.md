---
name: game-test-performance
description: Performance tests for the Godot game - frame time, stutter, load time and long sessions. Use after changing shaders, models, plants, lights or per-frame code, before a release, or when the game feels slow.
---

# Performance testing

From `waterworks_island/`, with nothing else heavy running:

    godot --path . --resolution 1920x1080 res://tests/speed.tscn -- --limit=16.6

It measures the fully mended island, the heaviest scene, at three spots with V-Sync off.

## Rules

1. Compare old and new back to back on the same machine. Export the old version with `git archive`, import it, and run the same test there.
2. Run each at least three times. Report median and 99th percentile frame times in milliseconds, not only frames per second.
3. Do not measure with `--fixed-fps`, `--headless` or `render_loop_enabled = false`: those do not show real speed.
4. State the machine. A fast desktop says little about a phone or a browser, so leave plenty of room and say what was not measured.
5. For a slow spot, change one thing at a time (shadows, grass, water, resolution) to find the cause before fixing.
6. For long sessions, watch `Performance.MEMORY_STATIC` and `Performance.OBJECT_NODE_COUNT` while sailing between the chart and the island ten times. Both should level off.

Targets: 60 frames a second (16.6 ms) on a desktop, 30 (33 ms) on a mid-range phone or in a browser.
