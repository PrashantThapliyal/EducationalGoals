# Waterworks Island

Playable demo for the maths game (Grades 6 to 8), made in Godot 4.6 with GDScript and the Compatibility renderer.
The home screen is a sea chart of islands, one maths theme each. Only Waterworks Island is built; its theme is ratios
and percentages. The player sails there, explores a dry 3D island on foot, finds tools, and mends six places. The first
playthrough has 13 puzzles. After it every island opens, and each offers easy, normal, hard and extreme (11 puzzles
each here). A water garden is open for free building, and eight carved stones are hidden around the island.

## Run it

Open this folder in Godot 4.6 and press Play, or run `godot --path .`.

Controls: click or tap to walk, or use WASD or the arrow keys (Shift runs faster, Space jumps). Drag to look around,
scroll to zoom. E opens a place, Esc leaves it. In a channel puzzle drag, or tap along a row, to dig.

## Where things are

| Folder | What it holds |
| --- | --- |
| `assets` | Every 3D model as its own file, with its source and picture. See `assets/README.md` |
| `data/islands.json` | The islands on the sea chart: name, theme, position, and whether it can be visited yet |
| `data/sites.json` | Every place and puzzle stage: what it teaches, its layout, a working solution, and the notation shown afterwards |
| `data/island.json`, `ground.bin`, `grass.bin` | The map and the shape of the land. Made by `tools/make_island.py` |
| `scripts/core` | Rules with no drawing: exact fractions, channel flow, mixing, the lift, saving, sound |
| `scripts/puzzles` | The three puzzle screens, sharing one frame (`puzzle_view.gd`) |
| `scripts/world3d` | The sea chart, the island, walking, the camera, people and plants |
| `shaders` | Ground, plants, buildings, sea, streams and sky |
| `scripts/draw` | The look: palette and fonts (`pal.gd`), shading, icons, fraction and ratio pictures |

## Add a puzzle stage

Add an entry to one of a place's `runs` (`story`, `easy`, `normal`, `hard`, `extreme`) in `data/sites.json`; no code is needed. For a channel puzzle give the `grid`,
`source`, `rocks`, `basins` (each with the fraction it needs), a `solution` and a `reveal`. Then run the checks:
they refuse a stage whose solution does not work. `tools/make_stages.py` made the present set and keeps existing boards.

## Checks

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
godot --path . --fixed-fps 60 res://tests/playthrough.tscn -- --part=story --shots=/some/folder
```

The first is needed once after cloning. The second checks the maths, every stored solution and that the island can be
walked. The third plays with real mouse events and saves pictures; its parts are
`story`, `story2`, `easy`, `normal`, `hard` and `extreme`, and they can run side by side.

## Builds

`export_presets.cfg` has macOS, Windows and browser presets. `tools/build_web.sh` makes the browser preview.
The macOS build is not signed with an Apple developer certificate, so macOS asks for confirmation the first time.

The fonts are Marcellus and Alegreya Sans, both under the SIL Open Font License (see `fonts/`).
