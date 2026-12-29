# Graph Report - waterworks_island  (2026-12-29)

## Corpus Check
- 97 files · ~52,531 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 793 nodes · 2084 edges · 36 communities (25 shown, 11 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 2 edges (avg confidence: 0.95)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- channel_puzzle.gd
- main.gd
- mesh_paint.gd
- make_stages.py
- lift_puzzle.gd
- island.gd
- mix_puzzle.gd
- asset_source.gd
- world3d/person.gd
- pal.gd
- playthrough.gd
- puzzle_view.gd
- cistern.gd
- mesh_kit.gd
- terrain.gd
- assets.gd
- source/person.gd
- landmark.gd
- The Lighthouse
- The Warm Baths
- The Spring
- The Boat Lift
- _ready()
- The Old Orchard
- The Terraces
- footfall.gd
- Assets
- walkway.gd
- source/wonders.gd
- build_web.sh

## God Nodes (most connected - your core abstractions)
1. `draw()` - 28 edges
2. `_ready()` - 24 edges
3. `ellipse()` - 22 edges
4. `rounded()` - 20 edges
5. `draw()` - 20 edges
6. `The Lighthouse` - 20 edges
7. `_build_hud()` - 19 edges
8. `_paint_board()` - 19 edges
9. `scene()` - 19 edges
10. `The Warm Baths` - 18 edges

## Surprising Connections (you probably didn't know these)
- `Add a puzzle stage` --references--> `compare()`  [INFERRED]
  waterworks_island/README.md → waterworks_island/tools/make_stages.py
- `Add a puzzle stage` --references--> `guess()`  [INFERRED]
  waterworks_island/README.md → waterworks_island/tools/make_stages.py
- `build()` --calls--> `ring()`  [EXTRACTED]
  waterworks_island/assets/source/chart_island.gd → waterworks_island/assets/source/kit/asset_source.gd
- `_paint_kit()` --calls--> `color_sample()`  [EXTRACTED]
  waterworks_island/scripts/puzzles/mix_puzzle.gd → waterworks_island/scripts/world3d/mix_set.gd
- `_paint_board()` --calls--> `lip()`  [EXTRACTED]
  waterworks_island/scripts/puzzles/mix_puzzle.gd → waterworks_island/scripts/world3d/mix_set.gd

## Import Cycles
- None detected.

## Communities (36 total, 11 thin omitted)

### Community 0 - "channel_puzzle.gd"
Cohesion: 0.07
Nodes (74): add_path(), basin_ok(), can_link(), cell(), compute(), flow_at(), has_channel(), has_link() (+66 more)

### Community 1 - "main.gd"
Cohesion: 0.06
Nodes (64): add_item(), all_restored(), done(), finish_stage(), finished(), game_finished(), has_lens(), _load() (+56 more)

### Community 2 - "mesh_paint.gd"
Cohesion: 0.09
Nodes (72): want_warmth(), boat(), bubble(), _draw(), paint(), draw(), drop(), flower() (+64 more)

### Community 3 - "make_stages.py"
Cohesion: 0.06
Nodes (31): Educational game series, Add a puzzle stage, Builds, Checks, Run it, Waterworks Island, Where things are, at() (+23 more)

### Community 4 - "lift_puzzle.gd"
Cohesion: 0.08
Nodes (43): height(), is_solved(), load_level(), dig(), fanfare(), _make(), _make_water(), nope() (+35 more)

### Community 5 - "island.gd"
Cohesion: 0.10
Nodes (38): find_carving(), sail(), _show_keys(), seat(), above(), _animate_life(), arrive(), _camera() (+30 more)

### Community 6 - "mix_puzzle.gd"
Cohesion: 0.15
Nodes (31): blended(), _count(), is_solved(), load_level(), pour(), reset(), same_ratio(), take() (+23 more)

### Community 8 - "world3d/person.gd"
Cohesion: 0.11
Nodes (19): _chain(), _ease_pose(), _find_parts(), _leg(), _process(), signal stepped, _swing_chains(), handle() (+11 more)

### Community 10 - "playthrough.gd"
Cohesion: 0.36
Nodes (22): button(), click(), drag(), expect(), go(), level_count(), _mend_places(), move() (+14 more)

### Community 11 - "puzzle_view.gd"
Cohesion: 0.15
Nodes (22): _work_on(), _tool_pressed(), _add_button(), _advance(), _animate(), ask_hint(), _exit_tree(), kind_of() (+14 more)

### Community 12 - "cistern.gd"
Cohesion: 0.11
Nodes (9): build(), build(), column(), mark(), pool(), build(), build(), build() (+1 more)

### Community 13 - "mesh_kit.gd"
Cohesion: 0.14
Nodes (13): build(), _sail(), build(), finish(), box(), face(), gable(), is_empty() (+5 more)

### Community 14 - "terrain.gd"
Cohesion: 0.23
Nodes (18): _can_step(), _move(), _prints(), surface(), add_solid(), build_routes(), can_stand(), _clear() (+10 more)

### Community 15 - "assets.gd"
Cohesion: 0.16
Nodes (12): dress(), scene(), make(), _add_piece(), make(), _make_kits(), color_sample(), compare() (+4 more)

### Community 16 - "source/person.gd"
Cohesion: 0.25
Nodes (16): build(), part(), ring(), wheel(), blob(), cylinder(), disc(), lathe() (+8 more)

### Community 17 - "landmark.gd"
Cohesion: 0.16
Nodes (12): _leave(), mesh(), swarm(), _make_plants(), _add_beams(), _add_spray(), _add_steam(), make() (+4 more)

### Community 18 - "The Lighthouse"
Cohesion: 0.12
Nodes (16): The Lighthouse, The Lighthouse easy 1: Sharing in the ratio 2 : 1 : 1, The Lighthouse easy 2: 20% lamp oil, The Lighthouse easy 3: 75% of the way up the tower, The Lighthouse extreme 1: Sharing in the ratio 4 : 3 : 2, The Lighthouse extreme 2: Blending 75% and 50% to reach 62.5%, The Lighthouse extreme 3: From 12.5% to 87.5%, The Lighthouse hard 1: Sharing in the ratio 4 : 3 : 1 (+8 more)

### Community 19 - "The Warm Baths"
Cohesion: 0.13
Nodes (15): The Warm Baths, The Warm Baths easy 1: Scaling 1 : 3, The Warm Baths easy 2: 50% hot, The Warm Baths extreme 1: 45% hot, with 9 hot already in, The Warm Baths extreme 2: Comparing two close ratios, The Warm Baths extreme 3: Blending 80% and 20% to reach 65%, The Warm Baths hard 1: 35% hot, The Warm Baths hard 2: Comparing ratios with different totals (+7 more)

### Community 20 - "The Spring"
Cohesion: 0.15
Nodes (13): The Water Garden, The Spring, The Spring easy 1: Halves as percentages, The Spring easy 2: 50%, 25% and 25%, The Spring extreme 1: Sharing in the ratio 5 : 4 : 3, The Spring extreme 2: Shares of 72 litres, The Spring hard 1: Sharing in the ratio 3 : 2 : 1, The Spring hard 2: Percentages that do not halve neatly (+5 more)

### Community 21 - "The Boat Lift"
Cohesion: 0.17
Nodes (12): The Boat Lift, The Boat Lift easy 1: Doubling as a rate, The Boat Lift easy 2: 50% of the way up, The Boat Lift extreme 1: A steep rate from a raised start, The Boat Lift extreme 2: Choosing the rate for the last 62.5%, The Boat Lift hard 1: Choosing the rate that reaches 75%, The Boat Lift hard 2: From 25% to 100%, The Boat Lift normal 1: Predicting from one known pair (+4 more)

### Community 22 - "_ready()"
Cohesion: 0.20
Nodes (12): _make_life(), _make_light(), _make_materials(), _make_places(), _make_sea(), _make_streams(), _ready(), _shader() (+4 more)

### Community 23 - "The Old Orchard"
Cohesion: 0.18
Nodes (11): The Old Orchard, The Old Orchard easy 1: Sharing in the ratio 1 : 1 : 2, The Old Orchard easy 2: Sharing in the ratio 1 : 3, The Old Orchard extreme 1: Shares of 36 litres, The Old Orchard extreme 2: Sharing in the ratio 7 : 5, The Old Orchard hard 1: 37.5%, 25% and 37.5%, The Old Orchard hard 2: Sharing in the ratio 7 : 1, The Old Orchard normal 1: Shares of 40 litres (+3 more)

### Community 24 - "The Terraces"
Cohesion: 0.18
Nodes (11): The Terraces, The Terraces easy 1: Four equal shares of 25%, The Terraces easy 2: 75% and 25%, The Terraces extreme 1: Sharing in the ratio 5 : 4, The Terraces extreme 2: Shares of 90 litres, The Terraces hard 1: Shares of 48 litres, The Terraces hard 2: Sharing in the ratio 1 : 5, The Terraces normal 1: Sharing in the ratio 3 : 5 (+3 more)

### Community 25 - "footfall.gd"
Cohesion: 0.33
Nodes (7): _add(), bloom_with(), burst(), leave(), _ready(), step(), _on_step()

### Community 26 - "Assets"
Cohesion: 0.50
Nodes (3): Assets, Improve one, Look at one

## Knowledge Gaps
- **79 isolated node(s):** `Educational game series`, `Run it`, `Where things are`, `Checks`, `Builds` (+74 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 180 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **11 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_ready()` connect `main.gd` to `The Spring`, `walkway.gd`?**
  _High betweenness centrality (0.007) - this node is a cross-community bridge._
- **What connects `Educational game series`, `Run it`, `Where things are` to the rest of the system?**
  _79 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `channel_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.07438271604938272 - nodes in this community are weakly interconnected._
- **Why does `The Warm Baths` connect `The Warm Baths` to `mix_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `main.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.05760905760905761 - nodes in this community are weakly interconnected._
- **Why does `The Boat Lift` connect `The Boat Lift` to `lift_puzzle.gd`, `The Spring`?**
  _High betweenness centrality (0.002) - this node is a cross-community bridge._
- **Should `mesh_paint.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.08658008658008658 - nodes in this community are weakly interconnected._