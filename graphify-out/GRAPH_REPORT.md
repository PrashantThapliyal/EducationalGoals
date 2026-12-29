# Graph Report - waterworks_island  (2026-12-29)

## Corpus Check
- 124 files · ~77,633 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 1058 nodes · 2827 edges · 52 communities (40 shown, 12 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 2 edges (avg confidence: 0.95)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- mix_puzzle.gd
- channel_puzzle.gd
- make_stages.py
- lift_puzzle.gd
- world3d/person.gd
- island.gd
- asset_source.gd
- share_puzzle.gd
- walk.gd
- game_state.gd
- pal.gd
- landmark.gd
- chart_island.gd
- playthrough.gd
- terrain.gd
- puzzle_view.gd
- main.gd
- restored()
- kit.gd
- source/person.gd
- mesh_kit.gd
- The Lighthouse
- land.gd
- island_map.gd
- icon_button.gd
- The Warm Baths
- The Spring
- field.gd
- old_sfx.gd
- The Boat Lift
- footfall.gd
- _ready()
- The Old Orchard
- The Terraces
- source/boat.gd
- level_card.gd
- sound.gd
- tour.gd
- trail.gd
- Terraces tests
- scripts/assets.gd
- Assets
- pace.gd
- all.sh
- walk/build_web.sh
- tools/build_web.sh

## God Nodes (most connected - your core abstractions)
1. `draw()` - 30 edges
2. `ellipse()` - 26 edges
3. `rounded()` - 24 edges
4. `_ready()` - 24 edges
5. `_draw()` - 21 edges
6. `scene()` - 21 edges
7. `draw()` - 20 edges
8. `The Lighthouse` - 20 edges
9. `_build_hud()` - 19 edges
10. `_paint_board()` - 19 edges

## Surprising Connections (you probably didn't know these)
- `Add a puzzle stage` --references--> `compare()`  [INFERRED]
  waterworks_island/README.md → waterworks_island/tools/make_stages.py
- `Add a puzzle stage` --references--> `guess()`  [INFERRED]
  waterworks_island/README.md → waterworks_island/tools/make_stages.py
- `dressed()` --calls--> `scene()`  [EXTRACTED]
  terraces_test/walk/scripts/kit_person.gd → waterworks_island/scripts/world3d/assets.gd
- `make()` --calls--> `scene()`  [EXTRACTED]
  terraces_test/walk/scripts/person.gd → waterworks_island/scripts/world3d/assets.gd
- `_ready()` --listens_to--> `signal stepped`  [EXTRACTED]
  terraces_test/walk/scripts/walk.gd → waterworks_island/scripts/world3d/person.gd

## Import Cycles
- None detected.

## Communities (52 total, 12 thin omitted)

### Community 0 - "mix_puzzle.gd"
Cohesion: 0.06
Nodes (96): blended(), _count(), is_solved(), load_level(), pour(), reset(), same_ratio(), take() (+88 more)

### Community 1 - "channel_puzzle.gd"
Cohesion: 0.06
Nodes (90): add_path(), basin_ok(), can_link(), cell(), compute(), flow_at(), has_channel(), has_link() (+82 more)

### Community 2 - "make_stages.py"
Cohesion: 0.05
Nodes (36): Educational game series, hp(), loop(), rd(), rms(), wr(), Add a puzzle stage, Builds (+28 more)

### Community 3 - "lift_puzzle.gd"
Cohesion: 0.07
Nodes (48): height(), is_solved(), load_level(), drop(), _make(), _make_water(), note(), _play() (+40 more)

### Community 4 - "world3d/person.gd"
Cohesion: 0.07
Nodes (43): act(), _aim(), _choose(), dressed(), _follow(), _leg_to(), _load_rig(), _process() (+35 more)

### Community 5 - "island.gd"
Cohesion: 0.11
Nodes (37): next_goal(), above(), _animate_life(), arrive(), _camera(), click(), depart(), _drive_camera() (+29 more)

### Community 7 - "share_puzzle.gd"
Cohesion: 0.15
Nodes (33): _act(), _button(), _dark(), fair(), _fit(), _gate(), _label_chips(), _leave() (+25 more)

### Community 8 - "walk.gd"
Cohesion: 0.15
Nodes (28): forget(), glide_in(), _button(), _camera(), _come_back(), _dusk(), enter(), _flat() (+20 more)

### Community 9 - "game_state.gd"
Cohesion: 0.14
Nodes (23): add_item(), done(), find_carving(), finish_stage(), has_lens(), _load(), read_json(), _ready() (+15 more)

### Community 10 - "pal.gd"
Cohesion: 0.07
Nodes (3): build(), build(), names()

### Community 11 - "landmark.gd"
Cohesion: 0.11
Nodes (18): _leave(), make(), swarm(), _make_kits(), _add_beams(), _add_spray(), _add_steam(), make() (+10 more)

### Community 12 - "chart_island.gd"
Cohesion: 0.11
Nodes (13): build(), build(), build(), column(), mark(), pool(), ring(), rune() (+5 more)

### Community 13 - "playthrough.gd"
Cohesion: 0.33
Nodes (22): button(), click(), drag(), expect(), go(), level_count(), _mend_places(), move() (+14 more)

### Community 14 - "terrain.gd"
Cohesion: 0.18
Nodes (21): _can_step(), face(), _move(), _prints(), surface(), _wish(), add_solid(), build_routes() (+13 more)

### Community 15 - "puzzle_view.gd"
Cohesion: 0.17
Nodes (20): _work_on(), _tool_pressed(), _advance(), _animate(), ask_hint(), _exit_tree(), _how(), kind_of() (+12 more)

### Community 16 - "main.gd"
Cohesion: 0.20
Nodes (20): nope(), _build_home(), _build_hud(), close_journal(), _close_levels(), close_map(), _close_puzzle(), _corner_button() (+12 more)

### Community 17 - "restored()"
Cohesion: 0.17
Nodes (20): all_restored(), locked_by(), restored(), stages(), untold(), why_locked(), fanfare(), _ending() (+12 more)

### Community 18 - "kit.gd"
Cohesion: 0.25
Nodes (18): make(), block(), model(), painted(), plain(), put(), ribbon(), show() (+10 more)

### Community 19 - "source/person.gd"
Cohesion: 0.27
Nodes (16): build(), part(), wheel(), blob(), canopy(), lathe(), tube(), vertex() (+8 more)

### Community 20 - "mesh_kit.gd"
Cohesion: 0.21
Nodes (15): finish(), boulder(), box(), cylinder(), disc(), _flat(), gable(), is_empty() (+7 more)

### Community 21 - "The Lighthouse"
Cohesion: 0.12
Nodes (16): The Lighthouse, The Lighthouse easy 1: Sharing in the ratio 2 : 1 : 1, The Lighthouse easy 2: 20% lamp oil, The Lighthouse easy 3: 75% of the way up the tower, The Lighthouse extreme 1: Sharing in the ratio 4 : 3 : 2, The Lighthouse extreme 2: Blending 75% and 50% to reach 62.5%, The Lighthouse extreme 3: From 12.5% to 87.5%, The Lighthouse hard 1: Sharing in the ratio 4 : 3 : 1 (+8 more)

### Community 22 - "land.gd"
Cohesion: 0.23
Nodes (14): _along(), at(), away(), in_field(), mesh(), picture(), ribbon(), _shape() (+6 more)

### Community 23 - "island_map.gd"
Cohesion: 0.31
Nodes (14): open_map(), _chart_button(), _draw(), _gui_input(), _icon(), _land(), row(), _sheet() (+6 more)

### Community 24 - "icon_button.gd"
Cohesion: 0.20
Nodes (10): _make_palette(), _ready(), _add_button(), _gui_input(), make(), signal pressed, signal went_down, _ready() (+2 more)

### Community 25 - "The Warm Baths"
Cohesion: 0.13
Nodes (15): The Warm Baths, The Warm Baths easy 1: Scaling 1 : 3, The Warm Baths easy 2: 50% hot, The Warm Baths extreme 1: 45% hot, with 9 hot already in, The Warm Baths extreme 2: Comparing two close ratios, The Warm Baths extreme 3: Blending 80% and 20% to reach 65%, The Warm Baths hard 1: 35% hot, The Warm Baths hard 2: Comparing ratios with different totals (+7 more)

### Community 26 - "The Spring"
Cohesion: 0.15
Nodes (13): The Water Garden, The Spring, The Spring easy 1: Halves as percentages, The Spring easy 2: 50%, 25% and 25%, The Spring extreme 1: Sharing in the ratio 5 : 4 : 3, The Spring extreme 2: Shares of 72 litres, The Spring hard 1: Sharing in the ratio 3 : 2 : 1, The Spring hard 2: Percentages that do not halve neatly (+5 more)

### Community 27 - "field.gd"
Cohesion: 0.23
Nodes (12): _exit_tree(), grow_to(), health(), set_now(), show_state(), drop(), check(), cut() (+4 more)

### Community 28 - "old_sfx.gd"
Cohesion: 0.27
Nodes (12): dig(), drop(), fanfare(), _make(), _make_water(), nope(), note(), _play() (+4 more)

### Community 29 - "The Boat Lift"
Cohesion: 0.17
Nodes (12): The Boat Lift, The Boat Lift easy 1: Doubling as a rate, The Boat Lift easy 2: 50% of the way up, The Boat Lift extreme 1: A steep rate from a raised start, The Boat Lift extreme 2: Choosing the rate for the last 62.5%, The Boat Lift hard 1: Choosing the rate that reaches 75%, The Boat Lift hard 2: From 25% to 100%, The Boat Lift normal 1: Predicting from one known pair (+4 more)

### Community 30 - "footfall.gd"
Cohesion: 0.23
Nodes (9): mesh(), _add(), bloom_with(), burst(), leave(), _ready(), step(), _make_plants() (+1 more)

### Community 31 - "_ready()"
Cohesion: 0.30
Nodes (12): scene(), _make_decks(), _make_life(), _make_light(), _make_places(), _make_sea(), _make_village(), _ready() (+4 more)

### Community 32 - "The Old Orchard"
Cohesion: 0.18
Nodes (11): The Old Orchard, The Old Orchard easy 1: Sharing in the ratio 1 : 1 : 2, The Old Orchard easy 2: Sharing in the ratio 1 : 3, The Old Orchard extreme 1: Shares of 36 litres, The Old Orchard extreme 2: Sharing in the ratio 7 : 5, The Old Orchard hard 1: 37.5%, 25% and 37.5%, The Old Orchard hard 2: Sharing in the ratio 7 : 1, The Old Orchard normal 1: Shares of 40 litres (+3 more)

### Community 33 - "The Terraces"
Cohesion: 0.18
Nodes (11): The Terraces, The Terraces easy 1: Four equal shares of 25%, The Terraces easy 2: 75% and 25%, The Terraces extreme 1: Sharing in the ratio 5 : 4, The Terraces extreme 2: Shares of 90 litres, The Terraces hard 1: Shares of 48 litres, The Terraces hard 2: Sharing in the ratio 1 : 5, The Terraces normal 1: Sharing in the ratio 3 : 5 (+3 more)

### Community 34 - "source/boat.gd"
Cohesion: 0.20
Nodes (5): build(), _sail(), build(), face(), build()

### Community 35 - "level_card.gd"
Cohesion: 0.29
Nodes (8): finished(), game_finished(), unlocked(), choose_island(), _gui_input(), signal closed, signal picked, spot()

### Community 36 - "sound.gd"
Cohesion: 0.31
Nodes (9): _bed(), _files(), _looped(), place(), _play(), _ready(), step(), use() (+1 more)

### Community 37 - "tour.gd"
Cohesion: 0.52
Nodes (6): place_player(), snap_camera(), _key(), _moves(), _picture(), _ready()

### Community 38 - "trail.gd"
Cohesion: 0.53
Nodes (4): _arrow(), _column(), _light(), _ready()

### Community 39 - "Terraces tests"
Cohesion: 0.40
Nodes (4): Checks, Files that are not in this repository, Sub-levels, Terraces tests

### Community 41 - "Assets"
Cohesion: 0.50
Nodes (3): Assets, Improve one, Look at one

## Knowledge Gaps
- **83 isolated node(s):** `Educational game series`, `Sub-levels`, `Checks`, `Files that are not in this repository`, `build_web.sh script` (+78 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 195 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **12 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_ready()` connect `game_state.gd` to `pal.gd`, `The Spring`?**
  _High betweenness centrality (0.004) - this node is a cross-community bridge._
- **What connects `Educational game series`, `Sub-levels`, `Checks` to the rest of the system?**
  _83 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `mix_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.0642270351008215 - nodes in this community are weakly interconnected._
- **Why does `The Warm Baths` connect `The Warm Baths` to `mix_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._
- **Should `channel_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.06443298969072164 - nodes in this community are weakly interconnected._
- **Why does `go_home()` connect `main.gd` to `island.gd`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._
- **Should `make_stages.py` be split into smaller, more focused modules?**
  _Cohesion score 0.053410893707033315 - nodes in this community are weakly interconnected._