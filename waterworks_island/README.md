# Waterworks Island

Playable demo for the maths game (Grades 6 to 8), made in Godot 4.8 with GDScript and the Compatibility renderer.
The home screen is a sea chart of islands, one maths theme each. Only Waterworks Island is built; its theme is ratios
and percentages. The player sails there, explores a dry 3D island on foot, finds tools, and mends six places. The first
playthrough has 17 puzzles. After it every island opens, and each offers easy, normal, hard and extreme (13 or 14
puzzles each here). Puzzles are worked on out on the island itself: raised beds to dig, tubs to fill, a lift to ride. A water garden is open for free building, and eight carved stones are hidden around the island.

The first visit opens with a short story and teaches walking, looking, jumping and the map by having the player do each one. After that
blue arrows, a beam of light and a marker always lead to the next task, and the view turns to it whenever it changes.

## Run it

Open this folder in Godot 4.8 and press Play, or run `godot --path .`.

Controls: click or tap to walk, or use WASD or the arrow keys (Shift runs faster, Space jumps, a longer press jumps higher). Drag to look around,
scroll to zoom. E opens a place, M opens the map, Esc leaves either. In a channel puzzle drag, or tap along a row, to dig.

## Where things are

| Folder | What it holds |
| --- | --- |
| `assets` | Every 3D model as its own file, with its source and picture. See `assets/README.md` |
| `data/islands.json` | The islands on the sea chart: name, theme, position, and whether it can be visited yet |
| `data/sites.json` | Every place and puzzle stage: what it teaches, its layout, a working solution, and the notation shown afterwards |
| `data/story.json` | Every word of the story, the tasks, the first steps and what to do in each kind of puzzle |
| `data/island.json`, `ground.bin`, `grass.bin` | The map and the shape of the land. Made by `tools/make_island.py` |
| `scripts/core` | Rules with no drawing: exact fractions, channel flow, mixing, the lift, saving, sound |
| `scripts/puzzles` | The three kinds of puzzle: input, marks and hints drawn over the island, sharing one frame (`puzzle_view.gd`) |
| `scripts/world3d` | The sea chart, the island, walking, the camera, people and plants; what puzzles are worked on (`channel_bed.gd`, `mix_set.gd`, `lift_set.gd`); small surprises on the paths (`wonders.gd`); the arrows and beam that lead the way (`trail.gd`) |
| `shaders` | Ground, plants, buildings, sea, streams and sky |
| `scripts/draw` | The look: palette and fonts (`pal.gd`), shading, icons, fraction and ratio pictures |

## Add a puzzle stage

Add an entry to one of a place's `runs` (`story`, `easy`, `normal`, `hard`, `extreme`) in `data/sites.json`; no code is needed. For a channel puzzle give the `grid`,
`source`, `rocks`, `basins` (each with the fraction it needs), a `solution` and a `reveal`. Then run the checks:
they refuse a stage whose solution does not work. `tools/make_stages.py` made the present set and keeps existing boards.

Two kinds of stage come before the water moves: `guess` (a channel already dug, given as `stone`; the player marks how
high one cistern will fill) and `compare` (which of two covered tubs is warmer). A stage with its own `kind` can put
another sort of puzzle in the same place, as the Lighthouse does with sharing, mixing and lifting.

## Checks

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
godot --path . --fixed-fps 60 res://tests/playthrough.tscn -- --part=story --shots=/some/folder
```

`tests/all.sh /path/to/godot` runs every check that needs no window, side by side. `tests/speed.tscn` measures frame times.
The `game-test-*` skills in `.claude/skills` say when to use which.

Of the commands above, the first is needed once after cloning. The second checks the maths, every stored solution and that the island can be
walked. The third plays with real mouse events and saves pictures; its parts are
`story`, `story2`, `easy`, `normal`, `hard` and `extreme`, and they can run side by side.
`godot --headless --path . res://tests/footing.tscn` looks for places where she would sink into something. Run it after changing a model or moving a place.
`tests/tour.tscn` takes pictures from around the island (`--set=paths`, `walk` or `moves`, `--mended=0` to `6`).

## Builds

`export_presets.cfg` has macOS, Windows and browser presets. `tools/build_web.sh` makes the browser preview.
The macOS build is not signed with an Apple developer certificate, so macOS asks for confirmation the first time.

The fonts are Marcellus and Alegreya Sans, both under the SIL Open Font License (see `fonts/`).
