# Graph Report - waterworks_island  (2026-12-29)

## Corpus Check
- 105 files · ~61,993 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 870 nodes · 2365 edges · 37 communities (30 shown, 7 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 2 edges (avg confidence: 0.95)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- channel_puzzle.gd
- main.gd
- mix_puzzle.gd
- mesh_paint.gd
- puzzle_view.gd
- make_stages.py
- game_state.gd
- asset_source.gd
- landmark.gd
- pal.gd
- chart_island.gd
- playthrough.gd
- terrain.gd
- island.gd
- source/person.gd
- mesh_kit.gd
- _ready()
- sail()
- The Lighthouse
- The Warm Baths
- The Spring
- assets.gd
- The Boat Lift
- The Old Orchard
- The Terraces
- source/boat.gd
- next_goal()
- tour.gd
- world3d/person.gd
- trail.gd
- Assets
- all.sh
- build_web.sh

## God Nodes (most connected - your core abstractions)
1. `draw()` - 30 edges
2. `ellipse()` - 26 edges
3. `rounded()` - 24 edges
4. `_ready()` - 24 edges
5. `_draw()` - 21 edges
6. `draw()` - 20 edges
7. `The Lighthouse` - 20 edges
8. `_build_hud()` - 19 edges
9. `_paint_board()` - 19 edges
10. `scene()` - 19 edges

## Surprising Connections (you probably didn't know these)
- `Add a puzzle stage` --references--> `compare()`  [INFERRED]
  waterworks_island/README.md → waterworks_island/tools/make_stages.py
- `Add a puzzle stage` --references--> `guess()`  [INFERRED]
  waterworks_island/README.md → waterworks_island/tools/make_stages.py
- `build()` --calls--> `rune()`  [EXTRACTED]
  waterworks_island/assets/source/carved_stone.gd → waterworks_island/assets/source/kit/asset_source.gd
- `_paint_kit()` --calls--> `color_sample()`  [EXTRACTED]
  waterworks_island/scripts/puzzles/mix_puzzle.gd → waterworks_island/scripts/world3d/mix_set.gd
- `_paint_board()` --calls--> `lip()`  [EXTRACTED]
  waterworks_island/scripts/puzzles/mix_puzzle.gd → waterworks_island/scripts/world3d/mix_set.gd

## Import Cycles
- None detected.

## Communities (37 total, 7 thin omitted)

### Community 0 - "channel_puzzle.gd"
Cohesion: 0.07
Nodes (88): add_path(), basin_ok(), can_link(), cell(), compute(), flow_at(), has_channel(), has_link() (+80 more)

### Community 1 - "main.gd"
Cohesion: 0.07
Nodes (59): done(), locked_by(), restored(), stages(), why_locked(), nope(), _build_home(), _build_hud() (+51 more)

### Community 2 - "mix_puzzle.gd"
Cohesion: 0.08
Nodes (60): blended(), _count(), is_solved(), load_level(), pour(), reset(), same_ratio(), take() (+52 more)

### Community 3 - "mesh_paint.gd"
Cohesion: 0.10
Nodes (56): boat(), bubble(), _draw(), paint(), draw(), drop(), flower(), gear() (+48 more)

### Community 4 - "puzzle_view.gd"
Cohesion: 0.07
Nodes (50): finish_stage(), height(), is_solved(), load_level(), _close_puzzle(), _work_on(), _animate(), choose_gear() (+42 more)

### Community 5 - "make_stages.py"
Cohesion: 0.06
Nodes (31): Educational game series, Add a puzzle stage, Builds, Checks, Run it, Waterworks Island, Where things are, at() (+23 more)

### Community 6 - "game_state.gd"
Cohesion: 0.10
Nodes (33): add_item(), find_carving(), finished(), game_finished(), has_lens(), _load(), read_json(), _ready() (+25 more)

### Community 8 - "landmark.gd"
Cohesion: 0.08
Nodes (21): _leave(), make(), swarm(), _add_beams(), _add_spray(), _add_steam(), make(), _set_wet() (+13 more)

### Community 9 - "pal.gd"
Cohesion: 0.07
Nodes (3): build(), build(), names()

### Community 10 - "chart_island.gd"
Cohesion: 0.11
Nodes (13): build(), build(), build(), column(), mark(), pool(), ring(), rune() (+5 more)

### Community 11 - "playthrough.gd"
Cohesion: 0.33
Nodes (22): button(), click(), drag(), expect(), go(), level_count(), _mend_places(), move() (+14 more)

### Community 12 - "terrain.gd"
Cohesion: 0.17
Nodes (21): _can_step(), _make_plants(), _move(), _prints(), surface(), _wish(), add_solid(), build_routes() (+13 more)

### Community 13 - "island.gd"
Cohesion: 0.18
Nodes (18): seat(), _animate_life(), arrive(), click(), depart(), _drive_camera(), _enter(), enter_near() (+10 more)

### Community 14 - "source/person.gd"
Cohesion: 0.27
Nodes (16): build(), part(), wheel(), blob(), canopy(), lathe(), tube(), vertex() (+8 more)

### Community 15 - "mesh_kit.gd"
Cohesion: 0.21
Nodes (15): finish(), boulder(), box(), cylinder(), disc(), _flat(), gable(), is_empty() (+7 more)

### Community 16 - "_ready()"
Cohesion: 0.20
Nodes (17): all_restored(), scene(), make(), _make_decks(), _make_kits(), _make_life(), _make_light(), _make_places() (+9 more)

### Community 17 - "sail()"
Cohesion: 0.20
Nodes (17): untold(), fanfare(), _ending(), _look_ahead(), _mend(), sail(), say(), tell() (+9 more)

### Community 18 - "The Lighthouse"
Cohesion: 0.12
Nodes (16): The Lighthouse, The Lighthouse easy 1: Sharing in the ratio 2 : 1 : 1, The Lighthouse easy 2: 20% lamp oil, The Lighthouse easy 3: 75% of the way up the tower, The Lighthouse extreme 1: Sharing in the ratio 4 : 3 : 2, The Lighthouse extreme 2: Blending 75% and 50% to reach 62.5%, The Lighthouse extreme 3: From 12.5% to 87.5%, The Lighthouse hard 1: Sharing in the ratio 4 : 3 : 1 (+8 more)

### Community 19 - "The Warm Baths"
Cohesion: 0.13
Nodes (15): The Warm Baths, The Warm Baths easy 1: Scaling 1 : 3, The Warm Baths easy 2: 50% hot, The Warm Baths extreme 1: 45% hot, with 9 hot already in, The Warm Baths extreme 2: Comparing two close ratios, The Warm Baths extreme 3: Blending 80% and 20% to reach 65%, The Warm Baths hard 1: 35% hot, The Warm Baths hard 2: Comparing ratios with different totals (+7 more)

### Community 20 - "The Spring"
Cohesion: 0.15
Nodes (13): The Water Garden, The Spring, The Spring easy 1: Halves as percentages, The Spring easy 2: 50%, 25% and 25%, The Spring extreme 1: Sharing in the ratio 5 : 4 : 3, The Spring extreme 2: Shares of 72 litres, The Spring hard 1: Sharing in the ratio 3 : 2 : 1, The Spring hard 2: Percentages that do not halve neatly (+5 more)

### Community 21 - "assets.gd"
Cohesion: 0.22
Nodes (8): mesh(), _add(), bloom_with(), burst(), leave(), _ready(), step(), _on_step()

### Community 22 - "The Boat Lift"
Cohesion: 0.17
Nodes (12): The Boat Lift, The Boat Lift easy 1: Doubling as a rate, The Boat Lift easy 2: 50% of the way up, The Boat Lift extreme 1: A steep rate from a raised start, The Boat Lift extreme 2: Choosing the rate for the last 62.5%, The Boat Lift hard 1: Choosing the rate that reaches 75%, The Boat Lift hard 2: From 25% to 100%, The Boat Lift normal 1: Predicting from one known pair (+4 more)

### Community 23 - "The Old Orchard"
Cohesion: 0.18
Nodes (11): The Old Orchard, The Old Orchard easy 1: Sharing in the ratio 1 : 1 : 2, The Old Orchard easy 2: Sharing in the ratio 1 : 3, The Old Orchard extreme 1: Shares of 36 litres, The Old Orchard extreme 2: Sharing in the ratio 7 : 5, The Old Orchard hard 1: 37.5%, 25% and 37.5%, The Old Orchard hard 2: Sharing in the ratio 7 : 1, The Old Orchard normal 1: Shares of 40 litres (+3 more)

### Community 24 - "The Terraces"
Cohesion: 0.18
Nodes (11): The Terraces, The Terraces easy 1: Four equal shares of 25%, The Terraces easy 2: 75% and 25%, The Terraces extreme 1: Sharing in the ratio 5 : 4, The Terraces extreme 2: Shares of 90 litres, The Terraces hard 1: Shares of 48 litres, The Terraces hard 2: Sharing in the ratio 1 : 5, The Terraces normal 1: Sharing in the ratio 3 : 5 (+3 more)

### Community 25 - "source/boat.gd"
Cohesion: 0.20
Nodes (5): build(), _sail(), build(), face(), build()

### Community 26 - "next_goal()"
Cohesion: 0.29
Nodes (10): next_goal(), above(), _ease_load(), goal_spot(), _look_around(), _point(), _process(), _show_way() (+2 more)

### Community 27 - "tour.gd"
Cohesion: 0.36
Nodes (8): _camera(), place_player(), snap_camera(), _walled(), _key(), _moves(), _picture(), _ready()

### Community 28 - "world3d/person.gd"
Cohesion: 0.39
Nodes (8): _chain(), _drape(), _ease_pose(), _find_parts(), _leg(), _process(), signal stepped, _swing_chains()

### Community 29 - "trail.gd"
Cohesion: 0.53
Nodes (4): _arrow(), _column(), _light(), _ready()

### Community 30 - "Assets"
Cohesion: 0.50
Nodes (3): Assets, Improve one, Look at one

## Knowledge Gaps
- **79 isolated node(s):** `Educational game series`, `Run it`, `Where things are`, `Checks`, `Builds` (+74 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 184 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **7 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_ready()` connect `game_state.gd` to `pal.gd`, `The Spring`?**
  _High betweenness centrality (0.008) - this node is a cross-community bridge._
- **What connects `Educational game series`, `Run it`, `Where things are` to the rest of the system?**
  _79 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `channel_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.06562150055991041 - nodes in this community are weakly interconnected._
- **Why does `The Warm Baths` connect `The Warm Baths` to `mix_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `main.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.06921529175050302 - nodes in this community are weakly interconnected._
- **Why does `The Boat Lift` connect `The Boat Lift` to `puzzle_view.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `mix_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.07688492063492064 - nodes in this community are weakly interconnected._