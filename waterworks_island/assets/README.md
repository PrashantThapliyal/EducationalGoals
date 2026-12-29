# Assets

Every model in the game is its own file, so one can be improved without touching the rest.

| Where | What |
| --- | --- |
| `models/<name>.glb` | The model the game loads. Opens in Blender, Godot and most 3D viewers |
| `source/<name>.gd` | The script that builds it. One script may make a family, such as `house_0` to `house_5` |
| `source/kit/` | Shapes shared by the scripts: boxes, turned shapes, tubes, blobs, roofs |
| `preview/<name>.jpg` | A picture of each model as it looks in the game's light |
| `catalog.json` | Every model with its source script, triangle count and number of parts |

Colours shared across models are in `scripts/draw/pal.gd`. Clothes, skin and hair colours are in `Figure.LOOKS`.

## Look at one

Open `tools/asset_viewer.tscn` in Godot and press F6. Left and right change the model, drag turns it, W switches
between dry and watered, and for people the keys 1 to 6 show standing, walking, running, kneeling, cheering and waving.

## Improve one

Either edit its source script and bake it again:

    godot --headless --path . -s res://tools/bake_assets.gd -- bath_house

or replace the `.glb` with a better one from Blender or an artist. If you replace the file, do not bake that source
again, because baking overwrites it.

A replacement needs the same name and the same part names, because the game moves parts by name:

- buildings: `spin` turns, `grow...` swells as water returns, `pool` fills with water, `steam...`, `fountain` and
  `lamp` are places where effects appear, `platform` rises
- people: `hips`, `chest`, `head`, then `thigh`, `shin`, `foot`, `arm`, `fore`, `eye`, `brow` with `_l` and `_r`,
  `skirt_front`, `skirt_back`, the hanging pieces `braid_0...`, and `cape`, one
  sheet of cloth hanging along -Y that the game bends as she moves
- `chimes`: `chime0` to `chime5` swing; `cistern`, `spout`, `tub`: `pool` is the water
- `seagull` and `butterfly`: `left` and `right` wings; `boat`: `sail`

Models are in metres, stand on height 0 and face +Z. Colour is stored on the vertices, not in textures. The alpha of a
vertex colour has a meaning: on plants 1 is leaf and 0 is wood, on buildings less than 1 glows at dusk. Bright parts
below 0.1, such as runes and lamps, glow by day too.

The kit chamfers boxes, and baking paints shade into crevices and light onto tops (`MeshKit.paint`), so a source script
only needs plain colours. Shapes with a style of their own: `boulder`, `canopy`, `planks`, `gable` and `rune`.
