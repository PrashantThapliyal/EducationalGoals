# Waterworks Island

Playable demo for the maths game (Grades 6 to 8), made in Godot 4.6 with GDScript and the Compatibility renderer.
The player explores a dry island, finds tools, and mends six places. Each repair is a set of puzzles on
fractions, ratios or proportional relationships. A water garden is open for free building.

## Run it

Open this folder in Godot 4.6 and press Play, or run `godot --path .`.

Controls: click or tap to walk and to dig, or walk with WASD or the arrow keys. E opens a place, Esc leaves it.

## Where things are

| Folder | What it holds |
| --- | --- |
| `data/sites.json` | Every place and puzzle stage: what it teaches, its layout, a working solution, and the notation shown afterwards |
| `data/island.json` | The map. Made by `tools/make_island.py` |
| `scripts/core` | Rules with no drawing: exact fractions, channel flow, mixing, the lift, saving, sound |
| `scripts/puzzles` | The three puzzle screens, sharing one frame (`puzzle_view.gd`) |
| `scripts/world` | The island, scenery and people |
| `scripts/draw` | The look: palette and fonts (`pal.gd`), shading, icons, fraction and ratio pictures |

## Add a puzzle stage

Add an entry to a place's `stages` in `data/sites.json`; no code is needed. For a channel puzzle give the `grid`,
`source`, `rocks`, `basins` (each with the fraction it needs), a `solution` and a `reveal`. Then run the checks:
they refuse a stage whose solution does not work.

## Checks

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
godot --path . --fixed-fps 60 res://tests/playthrough.tscn -- --shots=/some/folder
```

The first is needed once after cloning. The second checks the maths, every stored solution and that the island can be
walked. The third plays the whole demo with real mouse events and saves pictures.

## Builds

`export_presets.cfg` has macOS, Windows and browser presets. `tools/build_web.sh` makes the browser preview.
The macOS build is not signed with an Apple developer certificate, so macOS asks for confirmation the first time.

The fonts are Marcellus and Alegreya Sans, both under the SIL Open Font License (see `fonts/`).
