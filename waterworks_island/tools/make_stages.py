#!/usr/bin/env python3
"""Writes data/sites.json: every place, and its puzzles for the first playthrough and the four difficulties.

Channel boards are listed by the shares they need; this script finds a board and a short working solution for each.
Boards that are already in the file are kept, so results stay the same from run to run (--fresh finds new ones).
"""
import json, os, random, sys
from collections import deque
from fractions import Fraction as F

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "sites.json")
DIRS = [(1, 0), (0, 1), (-1, 0), (0, -1)]


def plan(needs, rng):
    """A random list of splits and joins turning one whole into the needed shares."""
    streams, ops = [F(1)], []
    want = sorted(needs)
    for _ in range(12):
        if sorted(streams) == want:
            return ops, streams
        joins = [(i, j) for i in range(len(streams)) for j in range(len(streams)) if i < j]
        if joins and rng.random() < 0.42:
            i, j = rng.choice(joins)
            ops.append(("join", j, i))
            streams[i] += streams[j]
            streams.pop(j)
        else:
            i, k = rng.randrange(len(streams)), rng.choice([2, 2, 3])
            ops.append(("split", i, k))
            part = streams[i] / k
            streams[i] = part
            streams += [part] * (k - 1)
        if len(streams) > 6:
            return None
    return (ops, streams) if sorted(streams) == want else None


def path(a, goal, free, size, rng):
    seen, todo = {a: None}, deque([a])
    while todo:
        c = todo.popleft()
        if c == goal:
            out = []
            while c is not None:
                out.append(c)
                c = seen[c]
            return out[::-1]
        for d in rng.sample(DIRS, 4):
            n = (c[0] + d[0], c[1] + d[1])
            if n not in seen and (n == goal or n in free):
                seen[n] = c
                todo.append(n)
    return None


def embed(ops, streams, needs, basins, source, size, rocks, rng):
    free = {(x, y) for x in range(size[0]) for y in range(size[1])} - set(rocks) - set(basins) - {source}
    first = (source[0] + 1, source[1])
    if first not in free:
        return None
    free.discard(first)
    tips, lines = [first], [[source, first]]
    for op in ops:
        if op[0] == "split":
            _, i, k = op
            at = tips[i]
            if rng.random() < 0.35:  # walk on a little before dividing
                near = [n for n in ((at[0] + d[0], at[1] + d[1]) for d in DIRS) if n in free]
                if not near:
                    return None
                n = rng.choice(near)
                free.discard(n)
                lines.append([at, n])
                at = n
            near = [n for n in ((at[0] + d[0], at[1] + d[1]) for d in DIRS) if n in free]
            if len(near) < k:
                return None
            got = rng.sample(near, k)
            for n in got:
                free.discard(n)
                lines.append([at, n])
            tips[i] = got[0]
            tips += got[1:]
        else:
            _, j, i = op
            p = path(tips[j], tips[i], free, size, rng)
            if not p:
                return None
            free -= set(p)
            lines.append(p)
            tips.pop(j)
    left = list(range(len(basins)))
    order = list(range(len(tips)))
    rng.shuffle(order)
    for t in order:
        fits = [b for b in left if needs[b] == streams[t]]
        fits.sort(key=lambda b: abs(basins[b][0] - tips[t][0]) + abs(basins[b][1] - tips[t][1]))
        for b in fits:
            p = path(tips[t], basins[b], free, size, rng)
            if p:
                free -= set(p)
                lines.append(p)
                left.remove(b)
                break
        else:
            return None
    return lines


def tidy(lines):
    """Join pieces end to end so that each path is one stroke."""
    lines = [list(l) for l in lines if len(l) > 1]
    changed = True
    while changed:
        changed = False
        for a in lines:
            follow = [b for b in lines if b is not a and b[0] == a[-1]]
            if follow:
                b = max(follow, key=len)
                a.extend(b[1:])
                lines.remove(b)
                changed = True
                break
    return lines


def flows(lines, source):
    outs = {}
    for l in lines:
        for a, b in zip(l, l[1:]):
            outs.setdefault(a, set()).add(b)
    flow = {source: F(1)}
    order, seen = [], set()

    def visit(c):
        if c not in seen:
            seen.add(c)
            for n in outs.get(c, ()):
                visit(n)
            order.append(c)
    visit(source)
    for c in reversed(order):
        for n in outs.get(c, ()):
            flow[n] = flow.get(n, 0) + flow[c] / len(outs[c])
    return flow


def board(needs, seed, size=(6, 5), rocks=3):
    rng = random.Random(seed)
    needs = [F(n) for n in needs]
    source, best = (0, size[1] // 2), None
    ys = {1: [2], 2: [0, size[1] - 1], 3: [0, 2, size[1] - 1], 4: [0, 1, 3, size[1] - 1]}[len(needs)]
    if len(needs) == 2:
        ys = rng.choice([[0, 3], [1, 4], [0, 4], [1, 3]])
    plans = [p for p in (plan(needs, rng) for _ in range(9000)) if p]
    if not plans:
        raise SystemExit("no plan for %s" % needs)
    short = min(len(p[0]) for p in plans)
    plans = [p for p in plans if len(p[0]) <= short + 1]
    cells = [(x, y) for x in range(1, size[0] - 1) for y in range(size[1])]
    for _ in range(15000):
        ops, streams = rng.choice(plans)
        at = [(size[0] - 1, y) for y in rng.sample(ys, len(ys))]
        stones = rng.sample([c for c in cells if c != (1, source[1])], rocks)
        lines = embed(ops, list(streams), needs, at, source, size, stones, rng)
        if lines:
            lines = tidy(lines)
            f = flows(lines, source)
            assert all(f[b] == n for b, n in zip(at, needs)), (needs, lines)
            cost = sum(len(l) - 1 for l in lines)
            if best is None or cost < best[0]:
                best = (cost, lines, stones, at)
    if not best:
        raise SystemExit("no board for %s" % needs)
    return {"grid": list(size), "source": list(source), "rocks": [list(c) for c in best[2]], "basins": [{"at": list(b), "need": "%d/%d" % (n.numerator, n.denominator)} for b, n in zip(best[3], needs)],
            "solution": [[list(c) for c in l] for l in best[1]]}


def number(x):
    x = float(x)
    return str(int(x)) if x == int(x) else ("%.1f" % x)


def dig(teaches, needs, how="band", amount=0, size=(6, 5), rocks=3, reveal=None):
    """how: band (a brass mark), percent, homes (a ratio of houses) or amount (litres out of a stated total)."""
    seed = "%s %s %s" % (teaches, needs, size)
    key = json.dumps([teaches, needs, how, amount, size, rocks])
    b = OLD.get(key) or board(needs, seed, size, rocks)
    parts = [F(n) for n in needs]
    unit = min(p for p in parts)
    scale = next(k for k in range(1, 40) if all((p / unit * k).denominator == 1 for p in parts))
    ratio = [int(p / unit * scale) for p in parts]
    exact = all((p * 1000).denominator == 1 for p in parts)
    for i, x in enumerate(b["basins"]):
        x.pop("homes", None), x.pop("label", None)
        if how == "homes":
            x["homes"] = ratio[i]
        elif how == "percent":
            x["label"] = number(parts[i] * 100) + "%"
        elif how == "amount":
            x["label"] = number(parts[i] * amount)
    if reveal is None:
        if how == "homes":
            reveal = ["h:" + ":".join(map(str, ratio)), "="] + sum([["c:" + number(p * 100) if exact else "f:%d/%d" % (p.numerator, p.denominator), ":"] for p in parts], [])[:-1]
        elif how == "amount":
            reveal = ["q:%s/%d" % (number(parts[0] * amount), amount), "=", "f:%d/%d" % (parts[0].numerator, parts[0].denominator)] + (["=", "c:" + number(parts[0] * 100)] if (parts[0] * 1000).denominator == 1 else [])
        else:
            reveal = sum([["c:" + number(p * 100), "+"] for p in parts], [])[:-1] + (["=", "c:100"] if len(parts) > 1 else [])
    out = {"teaches": teaches, **{k: b[k] for k in ("grid", "source", "rocks", "basins", "solution")}, "reveal": reveal, "key": key}
    if amount:
        out["amount"] = amount
    return out


def mix(teaches, want, capacity, solution, percent=False, **more):
    hot, cold = solution
    if "pours" in more:
        (a, b), (c, d) = more["pours"]
        hot, cold = a * solution[0] + c * solution[1], b * solution[0] + d * solution[1]
    share = F(hot, hot + cold) * 100
    reveal = ["r:%d:%d" % (hot, cold), "=", "c:" + number(share)] if percent else (["r:%d:%d" % tuple(want)] + (["=", "r:%d:%d" % (hot, cold)] if [hot, cold] != want else []))
    return {"teaches": teaches, "want": want, "capacity": capacity, "solution": solution, "percent": percent, "reveal": reveal, **more}


def lift(teaches, target, solution, total=0, reveal=None, **more):
    start = more.get("start", 0)
    if "gears" in more:
        turns, (n, d) = more["fixed_turns"], more["gears"][solution]
    else:
        turns, (n, d) = solution, more["rate"]
    gain = target - start
    if reveal is None:
        reveal = ["p:%d>%d" % (d, n), "::", "p:%d>%d" % (turns, gain)] if d != turns else ["p:%d>%d" % (turns, gain)]
        if total:
            reveal = ["p:%d>%d" % (turns, gain), "=", "c:" + number(F(gain, total) * 100)]
    out = {"teaches": teaches, "target": target, "solution": solution, "reveal": reveal, **more}
    if total:
        out["total"] = total
    return out


def guess(teaches, grid, stone, ask, reveal):
    """A channel that is dug already: how high will the water stand in one cistern?"""
    lines = [[tuple(c) for c in l] for l in stone]
    f = flows(lines, lines[0][0])
    ends = sorted({l[-1] for l in lines if not any(l[-1] == m[i] for m in lines for i in range(len(m) - 1))})
    basins = [{"at": list(e), "need": "%d/%d" % (f[e].numerator, f[e].denominator), **({"ask": True} if e == tuple(ask) else {"plain": True})} for e in ends]
    return {"teaches": teaches, "guess": True, "grid": grid, "source": stone[0][0], "stone": stone, "basins": basins, "reveal": reveal}


def compare(teaches, a, b):
    """Two covered tubs: which is warmer?"""
    x, y = [F(p[0], sum(p)) * 100 for p in (a, b)]
    return {"teaches": teaches, "compare": [a, b], "reveal": ["r:%d:%d" % tuple(a), "=", "c:" + number(x), "::", "r:%d:%d" % tuple(b), "=", "c:" + number(y)]}


OLD = {}
if os.path.exists(OUT) and "--fresh" not in sys.argv:
    for s in json.load(open(OUT))["sites"]:
        for stages in s.get("runs", {}).values():
            for g in stages:
                if "key" in g:
                    OLD[g["key"]] = g

BIG = (7, 5)
SITES = [
    {"id": "spring", "name": "The Spring", "kind": "channel", "item": "trowel", "after": [], "runs": {
        "story": [dig("The whole stream is 100%", ["1"], size=(5, 4), rocks=3), guess("A guess first: how high is half?", [5, 4], [[[0, 2], [1, 2], [2, 2], [2, 1], [3, 1], [4, 1]], [[2, 2], [2, 3], [3, 3], [4, 3]]], [4, 1], ["f:1/2", "=", "c:50"]), dig("Sharing 1 : 1 gives 50% each", ["1/2", "1/2"], size=(5, 4), rocks=2)],
        "easy": [dig("Halves as percentages", ["1/2", "1/2"], "percent"), dig("50%, 25% and 25%", ["1/2", "1/4", "1/4"], "percent")],
        "normal": [dig("Halving again: 12.5%", ["3/4", "1/8", "1/8"], "percent"), dig("Sharing in the ratio 1 : 2", ["1/3", "2/3"], "homes")],
        "hard": [dig("Sharing in the ratio 3 : 2 : 1", ["1/2", "1/3", "1/6"], "homes", size=BIG), dig("Percentages that do not halve neatly", ["5/8", "1/4", "1/8"], "percent", size=BIG)],
        "extreme": [dig("Sharing in the ratio 5 : 4 : 3", ["5/12", "1/3", "1/4"], "homes", size=BIG, rocks=2), dig("Shares of 72 litres", ["7/12", "1/4", "1/6"], "amount", 72, size=BIG, rocks=2)]}},
    {"id": "terraces", "name": "The Terraces", "kind": "channel", "after": ["spring"], "runs": {
        "story": [guess("A guess first: half of a half is 25%", [6, 5], [[[0, 2], [1, 2], [2, 2], [2, 1], [2, 0], [3, 0], [4, 0], [5, 0]], [[2, 2], [2, 3], [3, 3], [4, 3], [4, 2], [5, 2]], [[4, 3], [4, 4], [5, 4]]], [5, 2], ["c:50", "=", "c:25", "+", "c:25"]), dig("Streams that meet add up: 75% and 25%", ["3/4", "1/4"], reveal=["c:50", "+", "c:25", "=", "c:75"])],
        "easy": [dig("Four equal shares of 25%", ["1/4", "1/4", "1/4", "1/4"], "percent"), dig("75% and 25%", ["1/4", "3/4"], "percent")],
        "normal": [dig("Sharing in the ratio 3 : 5", ["3/8", "5/8"], "homes"), dig("37.5% and 62.5%", ["5/8", "3/8"], "percent", size=BIG)],
        "hard": [dig("Shares of 48 litres", ["1/6", "1/3", "1/2"], "amount", 48, size=BIG), dig("Sharing in the ratio 1 : 5", ["1/6", "5/6"], "homes")],
        "extreme": [dig("Sharing in the ratio 5 : 4", ["5/9", "4/9"], "homes", size=BIG, rocks=2), dig("Shares of 90 litres", ["2/9", "7/9"], "amount", 90, size=BIG, rocks=2)]}},
    {"id": "orchard", "name": "The Old Orchard", "kind": "channel", "after": ["terraces"], "runs": {
        "story": [dig("Every home the same: 1 : 1 : 1", ["1/3", "1/3", "1/3"], "homes"), dig("Sharing in the ratio 2 : 1", ["2/3", "1/3"], "homes")],
        "easy": [dig("Sharing in the ratio 1 : 1 : 2", ["1/4", "1/4", "1/2"], "homes"), dig("Sharing in the ratio 1 : 3", ["1/4", "3/4"], "homes")],
        "normal": [dig("Shares of 40 litres", ["1/4", "3/4"], "amount", 40), dig("Shares of 24 litres", ["1/3", "2/3"], "amount", 24)],
        "hard": [dig("37.5%, 25% and 37.5%", ["3/8", "1/4", "3/8"], "percent", size=BIG), dig("Sharing in the ratio 7 : 1", ["7/8", "1/8"], "homes")],
        "extreme": [dig("Shares of 36 litres", ["1/9", "1/3", "5/9"], "amount", 36, size=BIG, rocks=2), dig("Sharing in the ratio 7 : 5", ["7/12", "5/12"], "homes", size=BIG, rocks=2)]}},
    {"id": "bath", "name": "The Warm Baths", "kind": "mix", "item": "ladle", "after": ["spring"], "runs": {
        "story": [mix("A ratio compares two amounts", [1, 2], 3, [1, 2]), compare("More hot water is not always warmer", [4, 6], [3, 2]), mix("The same ratio in a bigger tub", [1, 2], 9, [3, 6]), mix("A ratio as a percentage: 40% hot", [2, 3], 10, [4, 6], True, reveal=["r:2:3", "=", "r:4:6", "=", "c:40"])],
        "easy": [mix("Scaling 1 : 3", [1, 3], 8, [2, 6]), mix("50% hot", [1, 1], 10, [5, 5], True)],
        "normal": [mix("30% hot", [3, 7], 10, [3, 7], True), mix("Finding a missing part of a ratio", [2, 3], 20, [6, 9], must_fill=False, start_hot=6)],
        "hard": [mix("35% hot", [7, 13], 20, [7, 13], True), compare("Comparing ratios with different totals", [6, 9], [5, 3]), mix("Blending two mixtures to reach 5 : 3", [5, 3], 16, [3, 1], pours=[[3, 1], [1, 3]])],
        "extreme": [mix("45% hot, with 9 hot already in", [9, 11], 24, [9, 11], True, must_fill=False, start_hot=9), compare("Comparing two close ratios", [7, 8], [8, 10]), mix("Blending 80% and 20% to reach 65%", [13, 7], 20, [3, 1], True, pours=[[4, 1], [1, 4]])]}},
    {"id": "lift", "name": "The Boat Lift", "kind": "lift", "item": "gear", "after": ["spring"], "runs": {
        "story": [lift("Every turn adds the same height", 6, 3, rate=[2, 1]), lift("A rate that is not a whole number", 9, 6, rate=[3, 2]), lift("75% of the way up", 12, 4, 16, rate=[3, 1])],
        "easy": [lift("Doubling as a rate", 8, 4, rate=[2, 1]), lift("50% of the way up", 5, 4, 10, rate=[5, 4])],
        "normal": [lift("Predicting from one known pair", 15, 6, rate=[5, 2], marks=[[4, 10]]), lift("75% at 3 steps for 2 turns", 12, 8, 16, rate=[3, 2])],
        "hard": [lift("Choosing the rate that reaches 75%", 12, 1, 16, fixed_turns=8, gears=[[3, 4], [3, 2], [2, 1]]), lift("From 25% to 100%", 16, 8, 16, rate=[3, 2], start=4)],
        "extreme": [lift("A steep rate from a raised start", 15, 8, rate=[7, 4], marks=[[4, 8]], start=1), lift("Choosing the rate for the last 62.5%", 16, 2, 16, fixed_turns=8, gears=[[3, 2], [1, 1], [5, 4]], start=6)]}},
    {"id": "lighthouse", "name": "The Lighthouse", "kind": "channel", "after": ["orchard", "lift", "bath"], "runs": {
        "story": [dig("Sharing in the ratio 1 : 3 is 25% and 75%", ["1/4", "3/4"], "homes"), mix("25% lamp oil is 1 : 3", [1, 3], 12, [3, 9], True, kind="mix", reveal=["c:25", "=", "r:3:9", "=", "r:1:3"]),
                  lift("25% there already: the other 75%", 16, 6, 16, rate=[2, 1], start=4, kind="lift", reveal=["c:25", "+", "c:75", "=", "c:100"])],
        "easy": [dig("Sharing in the ratio 2 : 1 : 1", ["1/2", "1/4", "1/4"], "homes"), mix("20% lamp oil", [1, 4], 10, [2, 8], True, kind="mix"), lift("75% of the way up the tower", 12, 6, 16, rate=[2, 1], kind="lift")],
        "normal": [dig("Sharing in the ratio 5 : 3", ["5/8", "3/8"], "homes"), mix("40% lamp oil", [2, 3], 15, [6, 9], True, kind="mix"), lift("From 25% to 75%", 12, 6, 16, rate=[4, 3], start=4, kind="lift")],
        "hard": [dig("Sharing in the ratio 4 : 3 : 1", ["1/2", "3/8", "1/8"], "homes", size=BIG), mix("45% lamp oil", [9, 11], 20, [9, 11], True, kind="mix"), lift("Choosing the rate from a raised start", 12, 0, 16, fixed_turns=8, gears=[[1, 1], [3, 2], [5, 4]], start=4, kind="lift")],
        "extreme": [dig("Sharing in the ratio 4 : 3 : 2", ["4/9", "1/3", "2/9"], "homes", size=BIG, rocks=2), mix("Blending 75% and 50% to reach 62.5%", [5, 3], 16, [2, 4], True, pours=[[3, 1], [1, 1]], kind="mix"), lift("From 12.5% to 87.5%", 14, 8, 16, rate=[3, 2], start=2, kind="lift")]}},
    {"id": "garden", "name": "The Water Garden", "kind": "garden", "after": ["spring"], "grid": [8, 6], "source": [0, 2]},
]
CARVINGS = [["r:1:1", "=", "c:50"], ["r:1:3", "=", "c:25"], ["c:10", "=", "f:1/10"], ["c:75", "=", "f:3/4"], ["r:1:4", "=", "c:20"], ["c:50", "+", "c:50", "=", "c:100"], ["h:2:3", "=", "c:40", ":", "c:60"], ["c:12.5", "=", "f:1/8"]]


def dump(v):
    return json.dumps(v, separators=(",", ":"), ensure_ascii=False)


rows = []
for s in SITES:
    head = {k: v for k, v in s.items() if k != "runs"}
    if "runs" not in s:
        rows.append(dump(head))
        continue
    runs = ",\n".join('  "%s": [\n    %s]' % (r, ",\n    ".join(dump(g) for g in stages)) for r, stages in s["runs"].items())
    rows.append(dump(head)[:-1] + ',"runs":{\n' + runs + "}}")
with open(OUT, "w") as f:
    f.write('{"carvings":%s,\n"sites":[\n%s\n]}\n' % (dump(CARVINGS), ",\n".join(rows)))
for s in SITES:
    for r, stages in s.get("runs", {}).items():
        for g in stages:
            if "solution" in g and "grid" in g:
                print(s["id"], r, g["teaches"], "-", sum(len(l) - 1 for l in g["solution"]), "pieces")
