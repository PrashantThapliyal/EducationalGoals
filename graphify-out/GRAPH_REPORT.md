# Graph Report - waterworks_island  (2026-12-29)

## Corpus Check
- 85 files · ~43,850 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 661 nodes · 1765 edges · 36 communities (26 shown, 10 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- lift_puzzle.gd
- channel_puzzle.gd
- main.gd
- island.gd
- make_stages.py
- asset_source.gd
- mesh_kit.gd
- terrain.gd
- playthrough.gd
- bath_house.gd
- source/person.gd
- landmark.gd
- sea_chart.gd
- puzzle_view.gd
- mix_model.gd
- sfx.gd
- The Spring
- The Warm Baths
- The Boat Lift
- The Old Orchard
- The Terraces
- _ready()
- Waterworks Island
- world3d/person.gd
- asset_viewer.gd
- The Lighthouse
- Assets
- walkway.gd
- build_web.sh

## God Nodes (most connected - your core abstractions)
1. `ellipse()` - 28 edges
2. `draw()` - 27 edges
3. `rounded()` - 21 edges
4. `line()` - 20 edges
5. `draw()` - 20 edges
6. `_ready()` - 20 edges
7. `_build_hud()` - 18 edges
8. `_paint_board()` - 18 edges
9. `glow()` - 17 edges
10. `poly_grad()` - 16 edges

## Surprising Connections (you probably didn't know these)
- `_ready()` --calls--> `mesh()`  [EXTRACTED]
  waterworks_island/scripts/world3d/island.gd → waterworks_island/scripts/world3d/terrain.gd
- `build()` --calls--> `pool()`  [EXTRACTED]
  waterworks_island/assets/source/bath_house.gd → waterworks_island/assets/source/kit/asset_source.gd
- `_sail()` --calls--> `part()`  [EXTRACTED]
  waterworks_island/assets/source/boat.gd → waterworks_island/assets/source/kit/asset_source.gd
- `_sail()` --calls--> `tube()`  [EXTRACTED]
  waterworks_island/assets/source/boat.gd → waterworks_island/assets/source/kit/mesh_kit.gd
- `build()` --calls--> `box()`  [EXTRACTED]
  waterworks_island/assets/source/boat_lift.gd → waterworks_island/assets/source/kit/mesh_kit.gd

## Import Cycles
- None detected.

## Communities (36 total, 10 thin omitted)

### Community 0 - "lift_puzzle.gd"
Cohesion: 0.09
Nodes (76): want_warmth(), warmth(), boat(), bubble(), _draw(), paint(), draw(), drop() (+68 more)

### Community 1 - "channel_puzzle.gd"
Cohesion: 0.08
Nodes (70): add_path(), basin_ok(), can_link(), cell(), compute(), flow_at(), has_channel(), has_link() (+62 more)

### Community 2 - "main.gd"
Cohesion: 0.06
Nodes (57): add_item(), all_restored(), done(), find_carving(), finish_stage(), finished(), game_finished(), has_lens() (+49 more)

### Community 3 - "island.gd"
Cohesion: 0.10
Nodes (35): fanfare(), _close_puzzle(), _ending(), sail(), _show_keys(), _animate_life(), arrive(), _camera() (+27 more)

### Community 4 - "make_stages.py"
Cohesion: 0.09
Nodes (20): at(), dump(), nearest(), noise(), sample(), scatter(), smooth(), spline() (+12 more)

### Community 6 - "mesh_kit.gd"
Cohesion: 0.14
Nodes (13): build(), _sail(), build(), finish(), box(), face(), gable(), is_empty() (+5 more)

### Community 8 - "terrain.gd"
Cohesion: 0.20
Nodes (19): _can_step(), _move(), _on_step(), _wish(), add_solid(), build_routes(), can_stand(), _clear() (+11 more)

### Community 9 - "playthrough.gd"
Cohesion: 0.38
Nodes (18): button(), click(), drag(), expect(), go(), level_count(), _mend_places(), move() (+10 more)

### Community 10 - "bath_house.gd"
Cohesion: 0.12
Nodes (8): build(), build(), column(), mark(), ring(), build(), build(), build()

### Community 11 - "source/person.gd"
Cohesion: 0.25
Nodes (16): build(), part(), pool(), wheel(), blob(), cylinder(), disc(), lathe() (+8 more)

### Community 12 - "landmark.gd"
Cohesion: 0.18
Nodes (9): dress(), mesh(), swarm(), _make_plants(), _add_beams(), _add_spray(), _add_steam(), make() (+1 more)

### Community 13 - "sea_chart.gd"
Cohesion: 0.20
Nodes (11): seat(), depart(), _ride(), handle(), place(), _process(), _ready(), sail() (+3 more)

### Community 14 - "puzzle_view.gd"
Cohesion: 0.24
Nodes (13): _tool_pressed(), _add_button(), _advance(), _animate(), ask_hint(), _layout(), _load_stage(), _paint_board() (+5 more)

### Community 15 - "mix_model.gd"
Cohesion: 0.30
Nodes (13): blended(), _count(), is_solved(), load_level(), pour(), reset(), same_ratio(), take() (+5 more)

### Community 16 - "sfx.gd"
Cohesion: 0.25
Nodes (13): dig(), _make(), _make_water(), nope(), note(), _play(), _pluck_wave(), _process() (+5 more)

### Community 17 - "The Spring"
Cohesion: 0.17
Nodes (12): The Water Garden, The Spring, The Spring easy 1: Halves as percentages, The Spring easy 2: 50%, 25% and 25%, The Spring extreme 1: Sharing in the ratio 5 : 4 : 3, The Spring extreme 2: Shares of 72 litres, The Spring hard 1: Sharing in the ratio 3 : 2 : 1, The Spring hard 2: Percentages that do not halve neatly (+4 more)

### Community 18 - "The Warm Baths"
Cohesion: 0.17
Nodes (12): The Warm Baths, The Warm Baths easy 1: Scaling 1 : 3, The Warm Baths easy 2: 50% hot, The Warm Baths extreme 1: 45% hot, with 9 hot already in, The Warm Baths extreme 2: Blending 80% and 20% to reach 65%, The Warm Baths hard 1: 35% hot, The Warm Baths hard 2: Blending two mixtures to reach 5 : 3, The Warm Baths normal 1: 30% hot (+4 more)

### Community 19 - "The Boat Lift"
Cohesion: 0.17
Nodes (12): The Boat Lift, The Boat Lift easy 1: Doubling as a rate, The Boat Lift easy 2: 50% of the way up, The Boat Lift extreme 1: A steep rate from a raised start, The Boat Lift extreme 2: Choosing the rate for the last 62.5%, The Boat Lift hard 1: Choosing the rate that reaches 75%, The Boat Lift hard 2: From 25% to 100%, The Boat Lift normal 1: Predicting from one known pair (+4 more)

### Community 20 - "The Old Orchard"
Cohesion: 0.18
Nodes (11): The Old Orchard, The Old Orchard easy 1: Sharing in the ratio 1 : 1 : 2, The Old Orchard easy 2: Sharing in the ratio 1 : 3, The Old Orchard extreme 1: Shares of 36 litres, The Old Orchard extreme 2: Sharing in the ratio 7 : 5, The Old Orchard hard 1: 37.5%, 25% and 37.5%, The Old Orchard hard 2: Sharing in the ratio 7 : 1, The Old Orchard normal 1: Shares of 40 litres (+3 more)

### Community 21 - "The Terraces"
Cohesion: 0.18
Nodes (11): The Terraces, The Terraces easy 1: Four equal shares of 25%, The Terraces easy 2: 75% and 25%, The Terraces extreme 1: Sharing in the ratio 5 : 4, The Terraces extreme 2: Shares of 90 litres, The Terraces hard 1: Shares of 48 litres, The Terraces hard 2: Sharing in the ratio 1 : 5, The Terraces normal 1: Sharing in the ratio 3 : 5 (+3 more)

### Community 22 - "_ready()"
Cohesion: 0.31
Nodes (11): scene(), make(), _make_decks(), _make_life(), _make_light(), _make_places(), _make_sea(), _ready() (+3 more)

### Community 23 - "Waterworks Island"
Cohesion: 0.22
Nodes (7): Educational game series, Add a puzzle stage, Builds, Checks, Run it, Waterworks Island, Where things are

### Community 24 - "world3d/person.gd"
Cohesion: 0.43
Nodes (7): _chain(), _ease_pose(), _find_parts(), _leg(), _process(), signal stepped, _swing_chains()

### Community 25 - "asset_viewer.gd"
Cohesion: 0.39
Nodes (4): _ready(), show_model(), _unhandled_input(), _water()

### Community 26 - "The Lighthouse"
Cohesion: 0.33
Nodes (6): The Lighthouse, The Lighthouse easy 1: Sharing in the ratio 2 : 1 : 1, The Lighthouse extreme 1: Sharing in the ratio 4 : 3 : 2, The Lighthouse hard 1: Sharing in the ratio 4 : 3 : 1, The Lighthouse normal 1: Sharing in the ratio 5 : 3, The Lighthouse story 1: Sharing in the ratio 1 : 3 is 25% and 75%

### Community 27 - "Assets"
Cohesion: 0.50
Nodes (3): Assets, Improve one, Look at one

## Knowledge Gaps
- **66 isolated node(s):** `Educational game series`, `Run it`, `Where things are`, `Add a puzzle stage`, `Checks` (+61 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 157 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_ready()` connect `main.gd` to `The Spring`, `walkway.gd`?**
  _High betweenness centrality (0.005) - this node is a cross-community bridge._
- **What connects `Educational game series`, `Run it`, `Where things are` to the rest of the system?**
  _66 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `lift_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.08864569083447332 - nodes in this community are weakly interconnected._
- **Why does `The Warm Baths` connect `The Warm Baths` to `lift_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `channel_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.08031442241968557 - nodes in this community are weakly interconnected._
- **Why does `The Boat Lift` connect `The Boat Lift` to `lift_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `main.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.0629399585921325 - nodes in this community are weakly interconnected._