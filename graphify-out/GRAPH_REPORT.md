# Graph Report - waterworks_island  (2026-12-29)

## Corpus Check
- 119 files · ~71,812 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 989 nodes · 2624 edges · 53 communities (40 shown, 13 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 2 edges (avg confidence: 0.95)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- channel_puzzle.gd
- make_stages.py
- mesh_paint.gd
- walk.gd
- asset_source.gd
- world3d/person.gd
- game_state.gd
- pal.gd
- lift_puzzle.gd
- mix_puzzle.gd
- chart_island.gd
- playthrough.gd
- sfx.gd
- puzzle_view.gd
- island.gd
- landmark.gd
- terrain.gd
- mix_model.gd
- main.gd
- source/person.gd
- mesh_kit.gd
- island_map.gd
- _ready()
- The Lighthouse
- The Warm Baths
- The Spring
- old_sfx.gd
- footfall.gd
- sea_chart.gd
- icon_button.gd
- _mend()
- The Boat Lift
- restored()
- The Old Orchard
- The Terraces
- source/boat.gd
- world3d/boat.gd
- tour.gd
- level_card.gd
- trail.gd
- scripts/assets.gd
- Assets
- Terraces tests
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

## Communities (53 total, 13 thin omitted)

### Community 0 - "channel_puzzle.gd"
Cohesion: 0.06
Nodes (97): add_path(), basin_ok(), can_link(), cell(), compute(), flow_at(), has_channel(), has_link() (+89 more)

### Community 1 - "make_stages.py"
Cohesion: 0.05
Nodes (36): Educational game series, hp(), loop(), rd(), rms(), wr(), Add a puzzle stage, Builds (+28 more)

### Community 2 - "mesh_paint.gd"
Cohesion: 0.10
Nodes (54): boat(), bubble(), _draw(), paint(), draw(), drop(), flower(), gear() (+46 more)

### Community 3 - "walk.gd"
Cohesion: 0.08
Nodes (54): _along(), at(), away(), in_field(), mesh(), picture(), ribbon(), _shape() (+46 more)

### Community 5 - "world3d/person.gd"
Cohesion: 0.12
Nodes (29): act(), _aim(), _choose(), dressed(), _follow(), _leg_to(), _load_rig(), _process() (+21 more)

### Community 6 - "game_state.gd"
Cohesion: 0.14
Nodes (25): add_item(), all_restored(), done(), find_carving(), finish_stage(), has_lens(), _load(), read_json() (+17 more)

### Community 7 - "pal.gd"
Cohesion: 0.07
Nodes (3): build(), build(), names()

### Community 8 - "lift_puzzle.gd"
Cohesion: 0.14
Nodes (23): height(), is_solved(), _animate(), choose_gear(), _gear_spot(), _gui_input(), _leave(), _load_stage() (+15 more)

### Community 9 - "mix_puzzle.gd"
Cohesion: 0.18
Nodes (25): _paint_goal(), _beside(), _card(), _choose(), _drop_spot(), _drops(), _gui_input(), _load_stage() (+17 more)

### Community 10 - "chart_island.gd"
Cohesion: 0.11
Nodes (13): build(), build(), build(), column(), mark(), pool(), ring(), rune() (+5 more)

### Community 11 - "playthrough.gd"
Cohesion: 0.33
Nodes (22): button(), click(), drag(), expect(), go(), level_count(), _mend_places(), move() (+14 more)

### Community 12 - "sfx.gd"
Cohesion: 0.17
Nodes (22): dig(), drop(), _make(), _make_water(), nope(), note(), _play(), _pluck_wave() (+14 more)

### Community 13 - "puzzle_view.gd"
Cohesion: 0.16
Nodes (22): _work_on(), _tool_pressed(), _add_button(), _advance(), _animate(), ask_hint(), _exit_tree(), _how() (+14 more)

### Community 14 - "island.gd"
Cohesion: 0.16
Nodes (21): above(), _camera(), click(), _ease_load(), _enter(), enter_near(), goal_spot(), handle() (+13 more)

### Community 15 - "landmark.gd"
Cohesion: 0.13
Nodes (12): _leave(), _add_beams(), _add_steam(), make(), _set_wet(), tub(), fill(), give_back() (+4 more)

### Community 16 - "terrain.gd"
Cohesion: 0.21
Nodes (19): _can_step(), _move(), _prints(), surface(), _wish(), add_solid(), build_routes(), can_stand() (+11 more)

### Community 17 - "mix_model.gd"
Cohesion: 0.23
Nodes (19): blended(), _count(), is_solved(), load_level(), pour(), reset(), same_ratio(), take() (+11 more)

### Community 18 - "main.gd"
Cohesion: 0.24
Nodes (19): _build_home(), _build_hud(), close_journal(), _close_levels(), close_map(), _corner_button(), _fade(), _full() (+11 more)

### Community 19 - "source/person.gd"
Cohesion: 0.27
Nodes (16): build(), part(), wheel(), blob(), canopy(), lathe(), tube(), vertex() (+8 more)

### Community 20 - "mesh_kit.gd"
Cohesion: 0.21
Nodes (15): finish(), boulder(), box(), cylinder(), disc(), _flat(), gable(), is_empty() (+7 more)

### Community 21 - "island_map.gd"
Cohesion: 0.28
Nodes (15): _chart_button(), _draw(), _draw_land(), _gui_input(), _icon(), _land(), _ready(), row() (+7 more)

### Community 22 - "_ready()"
Cohesion: 0.16
Nodes (17): _make_decks(), _make_life(), _make_light(), _make_materials(), _make_places(), _make_sea(), _make_streams(), _make_village() (+9 more)

### Community 23 - "The Lighthouse"
Cohesion: 0.12
Nodes (16): The Lighthouse, The Lighthouse easy 1: Sharing in the ratio 2 : 1 : 1, The Lighthouse easy 2: 20% lamp oil, The Lighthouse easy 3: 75% of the way up the tower, The Lighthouse extreme 1: Sharing in the ratio 4 : 3 : 2, The Lighthouse extreme 2: Blending 75% and 50% to reach 62.5%, The Lighthouse extreme 3: From 12.5% to 87.5%, The Lighthouse hard 1: Sharing in the ratio 4 : 3 : 1 (+8 more)

### Community 24 - "The Warm Baths"
Cohesion: 0.13
Nodes (15): The Warm Baths, The Warm Baths easy 1: Scaling 1 : 3, The Warm Baths easy 2: 50% hot, The Warm Baths extreme 1: 45% hot, with 9 hot already in, The Warm Baths extreme 2: Comparing two close ratios, The Warm Baths extreme 3: Blending 80% and 20% to reach 65%, The Warm Baths hard 1: 35% hot, The Warm Baths hard 2: Comparing ratios with different totals (+7 more)

### Community 25 - "The Spring"
Cohesion: 0.15
Nodes (13): The Water Garden, The Spring, The Spring easy 1: Halves as percentages, The Spring easy 2: 50%, 25% and 25%, The Spring extreme 1: Sharing in the ratio 5 : 4 : 3, The Spring extreme 2: Shares of 72 litres, The Spring hard 1: Sharing in the ratio 3 : 2 : 1, The Spring hard 2: Percentages that do not halve neatly (+5 more)

### Community 26 - "old_sfx.gd"
Cohesion: 0.27
Nodes (12): dig(), drop(), fanfare(), _make(), _make_water(), nope(), note(), _play() (+4 more)

### Community 27 - "footfall.gd"
Cohesion: 0.20
Nodes (11): mesh(), swarm(), _add(), bloom_with(), burst(), leave(), _ready(), step() (+3 more)

### Community 28 - "sea_chart.gd"
Cohesion: 0.26
Nodes (13): finished(), game_finished(), unlocked(), choose_island(), sail(), handle(), place(), _process() (+5 more)

### Community 29 - "icon_button.gd"
Cohesion: 0.22
Nodes (8): _make_palette(), _ready(), _gui_input(), make(), signal pressed, signal went_down, _ready(), signal closed

### Community 30 - "_mend()"
Cohesion: 0.23
Nodes (13): fanfare(), _close_puzzle(), _ending(), _look_ahead(), _mend(), _said_by(), say(), face_way() (+5 more)

### Community 31 - "The Boat Lift"
Cohesion: 0.17
Nodes (12): The Boat Lift, The Boat Lift easy 1: Doubling as a rate, The Boat Lift easy 2: 50% of the way up, The Boat Lift extreme 1: A steep rate from a raised start, The Boat Lift extreme 2: Choosing the rate for the last 62.5%, The Boat Lift hard 1: Choosing the rate that reaches 75%, The Boat Lift hard 2: From 25% to 100%, The Boat Lift normal 1: Predicting from one known pair (+4 more)

### Community 32 - "restored()"
Cohesion: 0.35
Nodes (12): locked_by(), next_goal(), restored(), stages(), why_locked(), _draw_goal(), _draw_signs(), open_site() (+4 more)

### Community 33 - "The Old Orchard"
Cohesion: 0.18
Nodes (11): The Old Orchard, The Old Orchard easy 1: Sharing in the ratio 1 : 1 : 2, The Old Orchard easy 2: Sharing in the ratio 1 : 3, The Old Orchard extreme 1: Shares of 36 litres, The Old Orchard extreme 2: Sharing in the ratio 7 : 5, The Old Orchard hard 1: 37.5%, 25% and 37.5%, The Old Orchard hard 2: Sharing in the ratio 7 : 1, The Old Orchard normal 1: Shares of 40 litres (+3 more)

### Community 34 - "The Terraces"
Cohesion: 0.18
Nodes (11): The Terraces, The Terraces easy 1: Four equal shares of 25%, The Terraces easy 2: 75% and 25%, The Terraces extreme 1: Sharing in the ratio 5 : 4, The Terraces extreme 2: Shares of 90 litres, The Terraces hard 1: Shares of 48 litres, The Terraces hard 2: Sharing in the ratio 1 : 5, The Terraces normal 1: Sharing in the ratio 3 : 5 (+3 more)

### Community 35 - "source/boat.gd"
Cohesion: 0.20
Nodes (5): build(), _sail(), build(), face(), build()

### Community 36 - "world3d/boat.gd"
Cohesion: 0.27
Nodes (8): make(), seat(), _animate_life(), arrive(), depart(), _drive_camera(), _ride(), view()

### Community 37 - "tour.gd"
Cohesion: 0.43
Nodes (7): jump(), place_player(), snap_camera(), _key(), _moves(), _picture(), _ready()

### Community 38 - "level_card.gd"
Cohesion: 0.43
Nodes (4): _gui_input(), signal closed, signal picked, spot()

### Community 39 - "trail.gd"
Cohesion: 0.53
Nodes (4): _arrow(), _column(), _light(), _ready()

### Community 41 - "Assets"
Cohesion: 0.50
Nodes (3): Assets, Improve one, Look at one

## Knowledge Gaps
- **81 isolated node(s):** `Educational game series`, `Files that are not in this repository`, `build_web.sh script`, `Run it`, `Where things are` (+76 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 191 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **13 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_ready()` connect `game_state.gd` to `pal.gd`, `The Spring`?**
  _High betweenness centrality (0.006) - this node is a cross-community bridge._
- **What connects `Educational game series`, `Files that are not in this repository`, `build_web.sh script` to the rest of the system?**
  _81 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `channel_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.05590169608861198 - nodes in this community are weakly interconnected._
- **Why does `The Warm Baths` connect `The Warm Baths` to `mix_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `make_stages.py` be split into smaller, more focused modules?**
  _Cohesion score 0.053410893707033315 - nodes in this community are weakly interconnected._
- **Why does `The Boat Lift` connect `The Boat Lift` to `lift_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._
- **Should `mesh_paint.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.10364886303543099 - nodes in this community are weakly interconnected._