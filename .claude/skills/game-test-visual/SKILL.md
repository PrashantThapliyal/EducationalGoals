---
name: game-test-visual
description: Visual tests for the Godot game - screenshots, clipping, camera, lighting and text layout. Use after changing models, shaders, terrain, the camera or the interface, or when something is reported as clipping, floating, hidden or unreadable.
---

# Visual testing

Take pictures from `waterworks_island/` and look at every one. A run without errors does not mean that it looks right.

    godot --path . --fixed-fps 60 res://tests/tour.tscn -- --set=paths --mended=0 --shots=/folder
    godot --path . --fixed-fps 60 res://tests/playthrough.tscn -- --part=story --shots=/folder

Tour sets are `paths`, `walk` and `moves`; `--mended` runs from 0 (dry) to 6 (green). Run `story2` for the later places.
These need a window. Keep the mouse off it, because the real pointer can disturb the clicks.

## Look for

- **Clipping:** feet in floors, water inside boats and tubs, capes through bodies, people through walls, things that float.
- **Camera:** inside a wall or hill, the player hidden, the next goal out of view after a change of task.
- **Light:** blown-out whites, black shadows, flicker, seams. Check a dry, a green and an evening scene.
- **Interface:** text cut off or over busy scenery, buttons that overlap. Check 1280x720, 1920x1080, 1024x768 and 2400x1080.
- **Direction:** from any picture, can a newcomer say what to do next?

## For a reported fault

1. Reproduce it from the same spot and angle, and keep that picture.
2. Fix the cause in the shared code or the model's source, not the one spot. Then search for the same fault elsewhere.
3. Take the same picture again and compare.
4. If a rule can catch it, add it to an automatic check, as `tests/footing.gd` does for sinking feet.
