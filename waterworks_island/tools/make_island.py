"""Builds data/island.json: heights, scenery and the stream beds between sites.

Run from the project folder: python3 tools/make_island.py
"""
import heapq, json, math, random

N = 24
random.seed(20)
SITES = {"spring": (10, 5), "terraces": (6, 12), "orchard": (12, 11), "bath": (17, 8),
         "lift": (19, 14), "lighthouse": (9, 19), "garden": (14, 16)}
ITEMS = {"trowel": (13, 19), "ladle": (15, 12), "gear": (7, 15)}
START = (16, 20)

ph = [random.uniform(0, 6.28) for _ in range(4)]
def land(x, y):
    a = math.atan2(y - 12, x - 12)
    r = 10.4 + 0.9 * math.sin(3 * a + ph[0]) + 0.6 * math.sin(5 * a + ph[1]) + 0.3 * math.sin(9 * a + ph[2])
    return math.hypot(x - 12, y - 12) < r

cells = {(x, y) for x in range(N) for y in range(N) if land(x, y)}
for p in [*SITES.values(), *ITEMS.values(), START]:
    cells |= {(p[0] + dx, p[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
coast, frontier, d = {}, [c for c in cells if any((c[0]+a, c[1]+b) not in cells for a, b in ((1,0),(-1,0),(0,1),(0,-1)))], 1
while frontier:
    for c in frontier: coast[c] = d
    d += 1
    frontier = list({(c[0]+a, c[1]+b) for c in frontier for a, b in ((1,0),(-1,0),(0,1),(0,-1))} & cells - coast.keys())
h = {c: min(max(1, min(5, round(1 + (33 - c[0] - c[1]) / 5.5))), 2 * coast[c] - 1) for c in cells}

def path(a, b):
    q, best, prev = [(0, a)], {a: 0}, {}
    while q:
        k, c = heapq.heappop(q)
        if c == b: break
        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
            n = (c[0]+dx, c[1]+dy)
            if n not in cells or abs(h[n]-h[c]) > 1: continue
            near = any(max(abs(n[0]-s[0]), abs(n[1]-s[1])) <= 1 for s in SITES.values() if s not in (a, b))
            w = k + 1 + 0.6 * random.random() + max(0, h[n]-h[c]) * 3 + near * 6
            if w < best.get(n, 1e9):
                best[n] = w; prev[n] = c; heapq.heappush(q, (w, n))
    out = [b]
    while out[-1] != a: out.append(prev[out[-1]])
    return out[::-1]

# A stream runs once the site it starts from is mended.
streams = [{"from": a, "to": b, "path": path(SITES[a], SITES[b])} for a, b in
           [("spring", "terraces"), ("spring", "bath"), ("terraces", "orchard"), ("bath", "lift"), ("orchard", "garden"), ("terraces", "lighthouse")]]
keep = {tuple(p) for s in streams for p in s["path"]}
for s in [*SITES.values(), *ITEMS.values(), START]:
    keep |= {(s[0]+dx, s[1]+dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
props = []
houses = [(4, 9), (9, 14), (15, 6), (7, 8), (17, 17), (11, 17)]
for i, c in enumerate(houses):
    if c in cells and c not in keep:
        props.append({"kind": "house", "at": c, "v": i}); keep.add(c)
for c in sorted(cells - keep):
    r = random.random()
    if h[c] == 1 and coast[c] == 1:
        kind = "palm" if r < 0.16 else "rock" if r < 0.24 else None
    elif h[c] >= 4:
        kind = "cypress" if r < 0.34 else "rock" if r < 0.5 else None
    else:
        kind = "tree" if r < 0.2 else "bush" if r < 0.32 else "pillar" if r < 0.36 else "rock" if r < 0.4 else None
    if kind: props.append({"kind": kind, "at": c, "v": random.randrange(100)})
rows = ["".join(str(h[(x, y)]) if (x, y) in cells else "." for x in range(N)) for y in range(N)]
with open("data/island.json", "w") as f:
    f.write('{\n"rows": [\n' + ",\n".join(json.dumps(r) for r in rows) + "\n],\n")
    f.write('"start": ' + json.dumps(START) + ',\n"sites": ' + json.dumps(SITES) + ',\n"items": ' + json.dumps(ITEMS) + ",\n")
    f.write('"streams": [\n' + ",\n".join(json.dumps(s) for s in streams) + "\n],\n")
    f.write('"props": [\n' + ",\n".join(json.dumps(p) for p in props) + "\n]\n}\n")
print("\n".join(rows))
