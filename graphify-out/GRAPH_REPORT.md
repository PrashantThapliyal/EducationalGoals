# Graph Report - waterworks_island  (2026-12-29)

## Corpus Check
- 34 files · ~22,136 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 350 nodes · 1139 edges · 12 communities (10 shown, 2 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- channel_puzzle.gd
- mesh_paint.gd
- main.gd
- island.gd
- puzzle_view.gd
- sfx.gd
- The Spring
- lift_puzzle.gd
- mix_model.gd
- Waterworks Island
- make_island.py
- build_web.sh

## God Nodes (most connected - your core abstractions)
1. `ellipse()` - 35 edges
2. `line()` - 26 edges
3. `draw()` - 24 edges
4. `poly_grad()` - 20 edges
5. `shadow()` - 19 edges
6. `glow()` - 19 edges
7. `paint()` - 19 edges
8. `quad()` - 18 edges
9. `at()` - 17 edges
10. `flush()` - 17 edges

## Surprising Connections (you probably didn't know these)
- `open_site()` --calls--> `setup()`  [EXTRACTED]
  waterworks_island/scripts/main.gd → waterworks_island/scripts/puzzles/puzzle_view.gd
- `load_level()` --calls--> `cell()`  [EXTRACTED]
  waterworks_island/scripts/core/mix_model.gd → waterworks_island/scripts/core/flow_network.gd
- `shadow()` --calls--> `glow()`  [EXTRACTED]
  waterworks_island/scripts/draw/iso.gd → waterworks_island/scripts/draw/mesh_paint.gd
- `draw()` --calls--> `gear()`  [EXTRACTED]
  waterworks_island/scripts/draw/tokens.gd → waterworks_island/scripts/draw/icons.gd
- `draw()` --calls--> `line()`  [EXTRACTED]
  waterworks_island/scripts/draw/tokens.gd → waterworks_island/scripts/draw/mesh_paint.gd

## Import Cycles
- None detected.

## Communities (12 total, 2 thin omitted)

### Community 0 - "channel_puzzle.gd"
Cohesion: 0.10
Nodes (60): add_path(), basin_ok(), can_link(), cell(), compute(), flow_at(), has_channel(), has_link() (+52 more)

### Community 1 - "mesh_paint.gd"
Cohesion: 0.15
Nodes (48): want_warmth(), draw(), drop(), flower(), gear(), at(), box(), cylinder() (+40 more)

### Community 2 - "main.gd"
Cohesion: 0.08
Nodes (40): add_item(), all_restored(), done(), finish_stage(), has_lens(), has_progress(), _load(), locked_by() (+32 more)

### Community 3 - "island.gd"
Cohesion: 0.14
Nodes (28): _add_prop(), _build_paths(), click(), _cut(), _dashes(), _draw_beds(), _draw_marks(), _draw_water() (+20 more)

### Community 4 - "puzzle_view.gd"
Cohesion: 0.13
Nodes (27): flush(), centered(), draw(), _fraction(), home(), _homes(), raw_fraction(), _row() (+19 more)

### Community 5 - "sfx.gd"
Cohesion: 0.18
Nodes (23): dig(), fanfare(), _make(), _make_water(), nope(), note(), _play(), _pluck_wave() (+15 more)

### Community 6 - "The Spring"
Cohesion: 0.11
Nodes (24): The Warm Baths, The Water Garden, The Boat Lift, The Lighthouse, The Old Orchard, The Spring, The Terraces, The Warm Baths 1: A ratio compares two amounts (+16 more)

### Community 7 - "lift_puzzle.gd"
Cohesion: 0.16
Nodes (20): height(), is_solved(), glow(), choose_gear(), _gear_spot(), _gui_input(), _load_stage(), _on_slate() (+12 more)

### Community 8 - "mix_model.gd"
Cohesion: 0.17
Nodes (19): is_solved(), load_level(), pour(), reset(), same_ratio(), take(), total(), warmth() (+11 more)

### Community 9 - "Waterworks Island"
Cohesion: 0.22
Nodes (7): Educational game series, Add a puzzle stage, Builds, Checks, Run it, Waterworks Island, Where things are

## Knowledge Gaps
- **24 isolated node(s):** `Educational game series`, `Run it`, `Where things are`, `Add a puzzle stage`, `Checks` (+19 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 44 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_ready()` connect `main.gd` to `The Spring`?**
  _High betweenness centrality (0.011) - this node is a cross-community bridge._
- **What connects `Educational game series`, `Run it`, `Where things are` to the rest of the system?**
  _24 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `channel_puzzle.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.0985576923076923 - nodes in this community are weakly interconnected._
- **Why does `The Spring` connect `The Spring` to `channel_puzzle.gd`?**
  _High betweenness centrality (0.004) - this node is a cross-community bridge._
- **Should `mesh_paint.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.14912280701754385 - nodes in this community are weakly interconnected._
- **Why does `The Boat Lift` connect `The Spring` to `lift_puzzle.gd`?**
  _High betweenness centrality (0.004) - this node is a cross-community bridge._
- **Should `main.gd` be split into smaller, more focused modules?**
  _Cohesion score 0.08127721335268505 - nodes in this community are weakly interconnected._