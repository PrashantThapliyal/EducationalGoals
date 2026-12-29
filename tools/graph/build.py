#!/usr/bin/env python3
"""Build the knowledge graph for this repository with Graphify.

Graphify has no GDScript parser, so `graphify update` leaves the game code out.
This script reads the .gd files with tree-sitter-gdscript, adds the puzzle data,
lets Graphify extract everything else, and writes graphify-out/.

    uv tool install graphifyy==0.9.137 --with tree-sitter-gdscript==6.1.0
    "$(uv tool dir)/graphifyy/bin/python" tools/graph/build.py

--docs FILE adds design documents kept outside the repository (same JSON shape as
a Graphify extraction; an edge end may be "path::label" to point at code).
--out DIR writes somewhere other than graphify-out/.
"""
import argparse
import json
import re
import subprocess
import tempfile
from pathlib import Path

import tree_sitter
import tree_sitter_gdscript
from graphify.analyze import god_nodes, suggest_questions, surprising_connections
from graphify.build import build_from_json
from graphify.cluster import cluster, score_all
from graphify.export import to_json
from graphify.exporters.html import to_html
from graphify.extract import extract
from graphify.report import generate

ROOT = Path(__file__).resolve().parents[2]
GAME = "waterworks_island"
OTHER_CODE = (".py", ".sh", ".md")

nodes: dict[str, dict] = {}
edges: dict[tuple, dict] = {}


def nid(*parts: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", "_".join(parts).lower()).strip("_")


def node(id_: str, label: str, source: str, line: int = 0, kind: str = "code") -> str:
    nodes.setdefault(id_, {"id": id_, "label": label, "file_type": kind, "source_file": source,
                           "source_location": f"L{line + 1}", "_origin": "semantic"})
    return id_


def edge(a: str, b: str, relation: str, source: str, line: int = 0, confidence: str = "EXTRACTED") -> None:
    if a != b:
        edges.setdefault((a, b, relation), {
            "source": a, "target": b, "relation": relation, "confidence": confidence,
            "source_file": source, "source_location": f"L{line + 1}", "weight": 1.0, "_origin": "semantic"})


def walk(n):
    yield n
    for c in n.named_children:
        yield from walk(c)


def text(n) -> str:
    return n.text.decode()


def field(n, kind: str):
    return next((c for c in n.named_children if c.type == kind), None)


def read_scripts(files: list[str]) -> None:
    parser = tree_sitter.Parser(tree_sitter.Language(tree_sitter_gdscript.language()))
    scripts = {}  # path -> facts
    for path in files:
        tree = parser.parse((ROOT / path).read_bytes())
        s = {"id": node(nid(path), Path(path).name, path), "root": tree.root_node,
             "funcs": {}, "signals": {}, "types": {}, "base": None, "cls": None}
        for n in tree.root_node.named_children:
            if n.type == "class_name_statement":
                s["cls"] = text(field(n, "name"))
            elif n.type == "extends_statement":
                s["base"] = text(n).split(None, 1)[1].strip('"')
            elif n.type == "function_definition":
                name = text(field(n, "name"))
                f = s["funcs"][name] = node(nid(path, name), f"{name}()", path, n.start_point[0])
                edge(s["id"], f, "method", path, n.start_point[0])
            elif n.type == "signal_statement":
                name = text(field(n, "name"))
                g = s["signals"][name] = node(nid(path, "signal", name), f"signal {name}", path, n.start_point[0])
                edge(s["id"], g, "contains", path, n.start_point[0])
        scripts[path] = s

    classes = {s["cls"]: p for p, s in scripts.items() if s["cls"]}
    project = (ROOT / GAME / "project.godot").read_text()
    for name, res in re.findall(r'^(\w+)="\*res://(.+?)"', project, re.M):
        if f"{GAME}/{res}" in scripts:
            classes[name] = f"{GAME}/{res}"

    def res_path(res: str) -> str:
        return f"{GAME}/{res.removeprefix('res://')}"

    def base_of(path: str):
        b = scripts[path]["base"]
        if not b:
            return None
        return res_path(b) if b.startswith("res://") else classes.get(b)

    def lookup(path: str, kind: str, name: str):
        while path in scripts:
            if name in scripts[path][kind]:
                return scripts[path][kind][name]
            path = base_of(path)
        return None

    # Declared or constructed types of variables, so `island.enter_near()` resolves.
    for path, s in scripts.items():
        for n in walk(s["root"]):
            if n.type not in ("variable_statement", "typed_parameter"):
                continue
            src = text(n)
            m = (re.match(r"(?:@\w+\s+)*(?:var\s+)?(\w+)\s*:\s*(\w+)", src)
                 or re.match(r"(?:@\w+\s+)*var\s+(\w+)\s*:?=\s*(\w+)\.(?:new|make)\(", src))
            if m and m[2] in classes:
                s["types"][m[1]] = classes[m[2]]

    for path, s in scripts.items():
        if base_of(path):
            edge(s["id"], scripts[base_of(path)]["id"], "inherits", path)

        def scan(n, owner: str) -> None:
            line = n.start_point[0]
            if n.type == "function_definition":
                owner = s["funcs"].get(text(field(n, "name")), owner)
            elif n.type == "string" and text(n).strip('"').startswith("res://"):
                target = res_path(text(n).strip('"'))
                if target in scripts:
                    edge(s["id"], scripts[target]["id"], "imports", path, line)
                elif (ROOT / target).is_file():
                    edge(owner, node(nid(target), Path(target).name, target), "references", path, line)
            elif n.type == "call":
                name = text(n.named_children[0])
                if name in s["funcs"] or lookup(path, "funcs", name):
                    edge(owner, lookup(path, "funcs", name), "calls", path, line)
            elif n.type == "attribute":
                parts = n.named_children
                head = text(parts[0])
                where = path if head == "self" else classes.get(head) or s["types"].get(head)
                if where:
                    if where != path:
                        edge(s["id"], scripts[where]["id"], "references", path, line)
                    if len(parts) > 1 and parts[1].type == "attribute_call":
                        target = lookup(where, "funcs", text(parts[1].named_children[0]))
                        if target:
                            edge(owner, target, "calls", path, line)
                # signal.emit() / signal.connect(), on this script or a typed one
                for i, p in enumerate(parts):
                    if p.type == "attribute_call" and i:
                        verb = text(p.named_children[0])
                        if verb in ("emit", "connect"):
                            sig = text(parts[i - 1])
                            target = lookup(where if i == 2 and where else path, "signals", sig)
                            if target:
                                edge(owner, target, "emits" if verb == "emit" else "listens_to", path, line)
            elif n.type == "identifier" and n.parent.type == "arguments":
                # a method passed as a callback
                target = lookup(path, "funcs", text(n))
                if target:
                    edge(owner, target, "indirect_call", path, line)
            for c in n.named_children:
                scan(c, owner)

        scan(s["root"], s["id"])


def read_puzzles() -> None:
    path = f"{GAME}/data/sites.json"
    lines = (ROOT / path).read_text().splitlines()
    sites = json.loads("\n".join(lines))["sites"]
    views = {"channel": "channel_puzzle", "garden": "channel_puzzle", "mix": "mix_puzzle", "lift": "lift_puzzle"}
    data = node(nid(path), "sites.json", path, kind="document")
    for site in sites:
        line = next(i for i, t in enumerate(lines) if f'"id":"{site["id"]}"' in t.replace(" ", ""))
        place = node(nid("place", site["id"]), site["name"], path, line, "concept")
        edge(data, place, "contains", path, line)
        view = nid(f"{GAME}/scripts/puzzles/{views[site['kind']]}.gd")
        edge(place, view, "implemented_by", path, line)
        for need in site.get("after", []):
            edge(place, nid("place", need), "requires", path, line)
        for run, stages in site.get("runs", {}).items():
            for i, stage in enumerate(stages, 1):
                s = node(nid("stage", site["id"], run, str(i)), f"{site['name']} {run} {i}: {stage['teaches']}", path, line, "concept")
                edge(place, s, "contains", path, line)


def main() -> None:
    args = argparse.ArgumentParser()
    args.add_argument("--docs", type=Path)
    args.add_argument("--out", type=Path, default=ROOT / "graphify-out")
    opt = args.parse_args()
    out = opt.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    tracked = subprocess.run(["git", "ls-files", "-co", "--exclude-standard"], cwd=ROOT, check=True,
                             capture_output=True, text=True).stdout.splitlines()
    ours = [p for p in tracked if (ROOT / p).is_file() and not p.startswith((".claude/", "graphify-out/", "tools/graph/"))
            and "LICENSE" not in p and p != "CLAUDE.md"]
    read_scripts([p for p in ours if p.endswith(".gd")])
    read_puzzles()

    with tempfile.TemporaryDirectory() as cache:
        rest = extract([ROOT / p for p in ours if p.endswith(OTHER_CODE)], cache_root=Path(cache), root=ROOT)
    merged = {"nodes": rest["nodes"] + list(nodes.values()), "edges": rest["edges"] + list(edges.values()),
              "input_tokens": 0, "output_tokens": 0}

    if opt.docs:
        docs = json.loads(opt.docs.read_text())
        by_ref = {f"{n['source_file']}::{n['label']}": n["id"] for n in merged["nodes"]}
        known = {n["id"] for n in merged["nodes"]} | {n["id"] for n in docs["nodes"]}
        merged["nodes"] += [{**n, "_origin": "semantic"} for n in docs["nodes"]]
        for e in docs["edges"]:
            e = {**e, "source": by_ref.get(e["source"], e["source"]),
                 "target": by_ref.get(e["target"], e["target"]), "_origin": "semantic"}
            missing = [x for x in (e["source"], e["target"]) if x not in known]
            if missing:
                raise SystemExit(f"{opt.docs}: no node called {missing[0]}")
            merged["edges"].append(e)

    G = build_from_json(merged, root=ROOT, directed=True, dedup=False)
    communities = cluster(G)
    labels = {}
    for cid, members in communities.items():
        # Name each cluster after its best-connected file, place or document.
        heads = [m for m in members if re.search(r"\.\w+$", G.nodes[m]["label"])
                 or G.nodes[m].get("file_type") in ("concept", "document")] or members
        labels[cid] = G.nodes[max(heads, key=G.degree)]["label"]

    detection = {"total_files": len({n.get("source_file") for n in merged["nodes"]}),
                 "total_words": sum(len((ROOT / p).read_text(errors="ignore").split())
                                    for p in ours if p.endswith((".gd", *OTHER_CODE, ".json"))),
                 "files": {}}
    report = generate(G, communities, score_all(G, communities), labels, god_nodes(G),
                      surprising_connections(G, communities), detection, {"input": 0, "output": 0},
                      GAME if not opt.docs else f"{GAME} and design documents",
                      suggested_questions=suggest_questions(G, communities, labels))
    to_json(G, communities, str(out / "graph.json"), force=True, community_labels=labels)
    (out / "GRAPH_REPORT.md").write_text(report)
    to_html(G, communities, str(out / "graph.html"), community_labels=labels)
    print(f"{G.number_of_nodes()} nodes, {G.number_of_edges()} edges, {len(communities)} groups -> {out}")


if __name__ == "__main__":
    main()
