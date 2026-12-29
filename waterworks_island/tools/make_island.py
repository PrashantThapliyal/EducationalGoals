#!/usr/bin/env python3
"""Sculpts Waterworks Island: the ground, paths, stream beds, and where everything stands.

Writes data/island.json, data/ground.bin (heights and path wear) and data/grass.bin.
Needs numpy and scipy. Metres; x runs east, z runs south, the sea is at height 0.
Run it again after changing a place or a path, then run the tests: they check that every place can be reached.
"""
import json, os, sys
import numpy as np
from scipy import ndimage as nd

N, HALF = 177, 88.0  # one sample per metre
rng = np.random.default_rng(12)
Z, X = np.mgrid[0:N, 0:N].astype(float) - HALF


def noise(scale, seed):
    r = np.random.default_rng(seed)
    n = nd.gaussian_filter(r.standard_normal((N, N)), scale, mode="wrap")
    return n / np.abs(n).max()


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


SITES = {"spring": (-6, -30, 12.0), "terraces": (-34, -8, 7.0), "orchard": (-27, 21, 4.4), "bath": (27, -17, 8.0),
         "lift": (42, 9, 2.4), "lighthouse": (-48, 55, 5.2), "garden": (1, 7, 3.8)}
RADII = {"spring": 8, "terraces": 7, "orchard": 9, "bath": 10, "lift": 6, "lighthouse": 7, "garden": 10}
START = (12, 46)
ITEMS = {"trowel": (22, 38), "ladle": (17, -34), "gear": (-41, 9)}
JETTY = {"from": (12, 54), "to": (12, 69), "h": 1.15, "w": 1.5}
BRIDGE = {"from": (-34.5, 38.5), "to": (-42.5, 48.5), "h": 4.6, "w": 1.3}
# Paths: points to pass through. Ground along them is eased so they can always be walked.
PATHS = [
    [(12, 55), (12, 46), (9, 36), (8, 26), (4, 17), (1, 13)],
    [(1, 13), (-10, 16), (-19, 18), (-27, 27)],
    [(-19, 18), (-30, 12), (-41, 6), (-41, -3), (-36, -1)],
    [(-41, -3), (-45, -14), (-38, -25), (-27, -33), (-16, -31), (-10, -26)],
    [(6, 11), (15, 5), (20, -4), (21, -12)],
    [(21, -12), (17, -22), (14, -30), (6, -33), (0, -31)],
    [(20, -4), (30, -2), (39, 3), (41, 14)],
    [(8, 26), (20, 27), (33, 24), (41, 14)],
    [(-27, 27), (-31, 34), (-34, 38)],
    [(-43, 49.2), (-45, 51)],
    [(14, -30), (20, -37), (25, -44)],
    [(12, 46), (24, 41), (33, 33), (33, 24)],
]
STREAMS = [
    ("spring", "terraces", [(-6, -30), (-11, -25), (-17, -21), (-24, -17), (-30, -13), (-34, -8)]),
    ("spring", "bath", [(-6, -30), (-1, -24), (6, -21), (14, -19), (21, -18), (27, -17)]),
    ("terraces", "orchard", [(-34, -8), (-31, 1), (-24, 7), (-23, 14), (-27, 21)]),
    ("bath", "lift", [(27, -17), (35, -15), (42, -10), (43, -2), (42, 9)]),
    ("orchard", "garden", [(-27, 21), (-18, 24), (-10, 21), (-6, 12), (1, 7)]),
    ("orchard", "lighthouse", [(-27, 21), (-33, 27), (-37, 33), (-39, 39)]),
]
HOUSES = [(1, 27, 0.4, 0), (16, 21, -0.5, 1), (18, 33, -1.2, 2), (0, 36, 1.0, 3), (-13, 8, 0.8, 4), (24, 14, -0.9, 5), (-23, -1, 1.2, 1), (12, -8, 0.2, 2), (38, 21, -2.2, 0)]
CARVINGS = [(26, -47), (-52, -8), (3, -44), (51, 24), (-14, 41), (-54, 50), (35, -28), (-19, -9)]


def spline(points, step=0.5):
    p = np.array(points, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        n = max(2, int(np.hypot(*(q[i + 1] - q[i])) / step))
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-1]])


def sample(f, pts):
    return nd.map_coordinates(f, [pts[:, 1] + HALF, pts[:, 0] + HALF], order=1, mode="nearest")


def nearest(line):
    """Distance from every ground sample to a line, and the index of the closest line point."""
    seeds = np.ones((N, N), bool)
    d2 = np.full((N, N), 1e9)
    idx = np.zeros((N, N), int)
    for i, (px, pz) in enumerate(line):
        d = (X - px) ** 2 + (Z - pz) ** 2
        m = d < d2
        d2[m], idx[m] = d[m], i
    return np.sqrt(d2), idx


# --- the land -------------------------------------------------------------
ang = np.arctan2(Z, X)
reach = 57 + 5 * np.sin(ang * 3 + 0.6) + 3.5 * np.sin(ang * 5 + 2.0) + 4 * noise(9, 3)
inside = reach - np.hypot(X, Z * 1.04)
bay = 9 * np.exp(-((X - 14) ** 2 / 260 + (Z - 60) ** 2 / 120))
inside -= bay
islet = 10 + 2.5 * noise(6, 8) - np.hypot(X + 48, Z - 55)
inside = np.maximum(inside, islet)
for ox, oz, r in [(60, 44, 4.5), (-68, 8, 5), (40, -62, 5), (66, -20, 3.5), (-60, -44, 4)]:  # sea stacks
    inside = np.maximum(inside, r - np.hypot(X - ox, Z - oz))
h = np.where(inside < 0, -7 * smooth(0, 17, -inside) - 0.1, 0) + 1.7 * smooth(0, 9, inside) + 2.2 * smooth(8, 20, inside)
h += np.where(inside > 0, 1.2 * noise(7, 21) * smooth(8, 18, inside), 0)
plateau = smooth(0, 5.5, -(Z + 14 + 5 * np.sin(X * 0.09) + 4 * noise(5, 5)) - np.maximum(0, np.abs(X + 4) - 33) * 0.8)
h += plateau * 8.2 * smooth(3, 12, inside)
west = smooth(0, 6, 14 - np.hypot((X + 38) * 0.9, (Z + 9) * 0.75) + 2 * noise(5, 6))
h = np.where(west > 0, np.maximum(h, west * 7.0 * smooth(2, 9, inside)), h)
east = smooth(0, 4.5, 13 - np.hypot((X - 29) * 0.8, (Z + 15)) + 2 * noise(5, 7))
h = np.where((east > 0) & (inside > 0), np.maximum(h, east * 8.0 * smooth(0, 7, inside)), h)
peak = np.exp(-((X + 10) ** 2 / 190 + (Z + 47) ** 2 / 60)) * 19 + np.exp(-((X - 27) ** 2 / 60 + (Z + 47) ** 2 / 50)) * 8
h += peak * (0.75 + 0.4 * noise(3, 9)) * smooth(0, 9, inside)
stacks = np.zeros_like(h)
for ox, oz, r in [(60, 44, 4.5), (-68, 8, 5), (40, -62, 5), (66, -20, 3.5), (-60, -44, 4)]:
    stacks = np.maximum(stacks, smooth(0, 2.2, r - np.hypot(X - ox, Z - oz)) * r * 1.9)
h += stacks
h += np.where(inside > 6, 0.25 * noise(2.2, 31), 0)

for k, (sx, sz, sh) in SITES.items():
    r = RADII[k]
    w = 1 - smooth(r * 0.75, r * 1.5, np.hypot(X - sx, Z - sz))
    h = h * (1 - w) + sh * w
for hx, hz, _, _ in HOUSES:
    w = 1 - smooth(3.5, 6.5, np.hypot(X - hx, Z - hz))
    level = float(sample(h, np.array([[hx, hz]]))[0])
    h = h * (1 - w) + level * w

wear = np.zeros((N, N))
for p in PATHS:
    line = spline(p)
    along = sample(h, line)
    for _ in range(3):
        along = nd.gaussian_filter1d(along, 9, mode="nearest")
    along = np.maximum(along, 0.75)
    d, idx = nearest(line)
    w = 1 - smooth(1.6, 4.6, d)
    h = h * (1 - w) + along[idx] * w
    wear = np.maximum(wear, 1 - smooth(0.7, 1.9, d + 0.5 * noise(1.5, 40)))

streams = []
for a, b, p in STREAMS:
    line = spline(p)
    along = sample(h, line)
    along = nd.gaussian_filter1d(along, 2, mode="nearest")
    along = np.minimum.accumulate(along) - 0.05
    # leave the masonry at both ends level
    d, idx = nearest(line)
    bed = along[idx] - 0.55
    w = 1 - smooth(0.7, 2.3, d)
    h = np.where(d < 2.3, np.minimum(h, h * (1 - w) + bed * w), h)
    wear *= smooth(0.6, 1.6, d)
    streams.append({"from": a, "to": b, "path": [[round(float(x), 2), round(float(along[i]) - 0.18, 2), round(float(z), 2)] for i, (x, z) in enumerate(line) if i % 2 == 0 or i == len(line) - 1]})
h = np.maximum(h, -7)

# --- what grows and stands on it -------------------------------------------
gz, gx = np.gradient(h)
slope = np.hypot(gx, gz)
stream_d = np.min([nearest(spline(p))[0] for _, _, p in STREAMS], axis=0)
path_d = np.min([nearest(spline(p))[0] for p in PATHS], axis=0)
taken = []
for k, (sx, sz, _) in SITES.items():
    taken.append((sx, sz, RADII[k] + (1.5 if k != "orchard" else 0)))
taken += [(x, z, 5.0) for x, z, _, _ in HOUSES] + [(x, z, 2.5) for x, z in ITEMS.values()] + [(x, z, 3.0) for x, z in CARVINGS]


def at(f, x, z):
    return float(sample(f, np.array([[x, z]]))[0])


props = []


def scatter(kind, tries, gap, ok, path_gap=2.6):
    for _ in range(tries):
        x, z = rng.uniform(-66, 66, 2)
        y = at(h, x, z)
        if y < 0.7 or not ok(x, z, y, at(slope, x, z)) or at(path_d, x, z) < path_gap or at(stream_d, x, z) < 2.2:
            continue
        if any((x - a) ** 2 + (z - b) ** 2 < (r + gap * 0.4) ** 2 for a, b, r in taken):
            continue
        taken.append((x, z, gap * 0.6))
        props.append([kind, round(x, 2), round(z, 2), round(float(rng.uniform(0.8, 1.25)), 2), int(rng.integers(0, 100))])


grove = noise(8, 50)
scatter("palm", 900, 4.5, lambda x, z, y, s: y < 2.3 and s < 0.5)
scatter("pine", 700, 3.4, lambda x, z, y, s: y > 9 and s < 0.8)
scatter("tree", 1400, 4.2, lambda x, z, y, s: 2.4 < y < 11 and s < 0.6 and at(grove, x, z) > -0.05)
scatter("cypress", 260, 3.0, lambda x, z, y, s: 2.6 < y < 10 and s < 0.5 and at(grove, x, z) < 0.1)
scatter("rock", 420, 3.2, lambda x, z, y, s: s < 1.4)
scatter("bush", 900, 2.4, lambda x, z, y, s: 2.0 < y < 12 and s < 0.6, 1.8)
scatter("shell", 160, 2.0, lambda x, z, y, s: y < 1.6, 1.2)
for i in range(9):  # the old orchard, planted in rows
    ox, oz = SITES["orchard"][0] + (i % 3 - 1) * 5.2 + 1, SITES["orchard"][1] + (i // 3 - 1) * 5.2
    if i != 4 and at(stream_d, ox, oz) > 1.6 and at(path_d, ox, oz) > 1.6:
        props.append(["fruit_tree", round(ox, 2), round(oz, 2), 1.0, i * 11])

grass = []
for _ in range(60000):
    x, z = rng.uniform(-64, 64, 2)
    y = at(h, x, z) if len(grass) < 9000 else -1
    if y < 2.0 or at(slope, x, z) > 0.75 or at(path_d, x, z) < 1.5 or at(stream_d, x, z) < 1.3 or at(grove, x, z) + rng.uniform(-0.5, 0.5) < -0.25:
        continue
    if any((x - a) ** 2 + (z - b) ** 2 < (r * 0.55) ** 2 for a, b, r in taken[:7]) or any((x - a) ** 2 + (z - b) ** 2 < 9 for a, b, _, _ in HOUSES):
        continue
    grass += [(x, z, int(rng.integers(0, 256)))]

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
q = np.round((h + 10) * 1000).astype("<u2")
with open(os.path.join(out, "ground.bin"), "wb") as f:
    f.write(q.tobytes() + np.round(np.clip(wear, 0, 1) * 255).astype("u1").tobytes())
with open(os.path.join(out, "grass.bin"), "wb") as f:
    f.write(np.array([(round(x * 256), round(z * 256), v) for x, z, v in grass], "<i2").tobytes())


def dump(v):
    return json.dumps(v, separators=(",", ":"))


with open(os.path.join(out, "island.json"), "w") as f:
    f.write("{\n" + ",\n".join([
        '"samples":%d,"half":%g,"start":%s,"jetty":%s,"bridge":%s' % (N, HALF, dump(START), dump(JETTY), dump(BRIDGE)),
        '"sites":' + dump(SITES), '"items":' + dump(ITEMS), '"carvings":' + dump(CARVINGS),
        '"houses":' + dump(HOUSES),
        '"streams":[\n' + ",\n".join(dump(s) for s in streams) + "]",
        '"props":[\n' + ",\n".join(dump(p) for p in props) + "]"]) + "\n}\n")
print("%d props, %d tufts, top %.1f m" % (len(props), len(grass), h.max()))
if len(sys.argv) > 1:  # a picture to look at
    from PIL import Image
    s = np.clip(0.75 + (gx + gz) * 0.35, 0.3, 1.2)
    img = np.where((h > 0)[..., None], np.stack([90 + h * 8, 150 + h * 4, 80 + h * 6], -1) * s[..., None], np.stack([30 + h * 0, 120 + h * 10, 150 + h * 10], -1))
    img[wear > 0.4] = (220, 190, 130)
    img[(stream_d < 0.8)] = (60, 170, 230)
    img[(slope > 1.0) & (h > 0)] *= 0.55
    for k, x, z, _, _ in props:
        img[int(z + HALF), int(x + HALF)] = (20, 80, 30)
    Image.fromarray(np.clip(img, 0, 255).astype("u1")).resize((1062, 1062), 0).save(sys.argv[1])
