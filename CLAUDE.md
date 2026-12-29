# Knowledge graph

`graphify-out/` holds a [Graphify](https://github.com/Graphify-Labs/graphify) graph of this repository: scripts,
functions, signals, puzzle places and stages. Use it to find your way before searching files.

Install once per machine (the GDScript grammar is needed for the build script):

    uv tool install graphifyy==0.9.137 --with tree-sitter-gdscript==6.1.0

Ask it:

    graphify callers finish_stage
    graphify callees open_site
    graphify explain "The Warm Baths"
    graphify path "The Lighthouse" "flow_network.gd"
    graphify query "how does finishing a stage get saved" --budget 2000

After changing code or `data/sites.json`, rebuild it. Do not use `graphify update`: Graphify has no GDScript
parser, so it leaves the game code out.

    "$(uv tool dir)/graphifyy/bin/python" tools/graph/build.py

This repository is public. Design documents that are not already in it stay out of the committed graph
(`build.py --docs <file> --out <folder outside the repo>` adds them to a private copy).
