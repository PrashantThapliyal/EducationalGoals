# Terraces tests

Two small tests for a better first island, kept apart from `waterworks_island`.

- `puzzles/`: four water-sharing puzzles in plain shapes (one page, three.js). Serve the folder and open `index.html`.
- `walk/`: the playable Terraces in Godot 4.8. She walks up from the beach, the camera glides into a close-up of the
  fields, and the island changes after each sub-level. `T` switches to the current game's movement and sound.
  Browser copy: `walk/build_web.sh`. Mac app: `godot --headless --path walk --export-release macOS build/mac/Terraces.zip`.

## Sub-levels

`walk/data/sublevels.json` lists them in the order they are played. The close-up builds itself from an entry (who farms
there, how many fields, how much water, how wide the log is, what they say), so adding or moving one needs no new scene.
What the island looks like after each one is in `island()` in `walk/scripts/walk.gd`.

## Checks

From `walk/`, with Godot as `godot`:

- `godot --headless --path . -s tests/puzzles.gd`: every sub-level can be solved
- `godot --headless --fixed-fps 30 --path . tests/play.tscn`: plays it all, with wrong and right answers
- `godot --headless --fixed-fps 60 --path . tests/route.tscn`: the walk, the camera and the footsteps
- `tests/shots.tscn` takes pictures, `tests/pace.gd` measures foot speeds

## Files that are not in this repository

The kit models, animations and recordings are left out, so the walk needs them added first. The licence files inside the
Quaternius downloads say CC0, but quaternius.com now shows its own licence, which allows use in games and forbids passing
the files on as files. Leaving them out respects both.

| Folder in `walk/assets` | From | Licence in the download |
|---|---|---|
| `anim` | Universal Animation Library (Standard), store.godotengine.org/asset/quaternius | CC0 |
| `nature` | Stylized Nature MegaKit (Standard), same store | CC0 |
| `village` | Medieval Village MegaKit (Standard), same store | CC0 |
| `props` | Fantasy Props MegaKit (Standard), same store | CC0 |
| `snd/steps_*` | "Fantozzi's Footsteps", opengameart.org | CC0 |
| `snd/sand_*`, `splash` | "Water Splash and sand footsteps", opengameart.org | CC0 |
| `snd/birds`, `river`, `wind` | "Park ambiences", opengameart.org | CC0 |
| `snd/waves` | "Beach Ocean Waves", opengameart.org | CC0 |
| `snd/chop`, `win` | "tree chop fall thud", "Win Jingle", opengameart.org | CC0 |
| `snd/music` | Komiku, "De l'herbe sous les pieds", opengameart.org | CC0 |

`prepare.py` shrinks a kit's pictures; `prepare_sound.py` cuts and loops the recordings.
