"""Compares what two copies saw during dev/nettest.sh. Usage: netdiff.py host.log join2.log"""
import json, sys, bisect
A, B = [[json.loads(l) for l in open(p) if l.strip()] for p in sys.argv[1:3]]
ta = [r["at"] for r in A]
def near(rows, times, t):
    i = bisect.bisect_left(times, t); return min((rows[j] for j in (i - 1, i) if 0 <= j < len(rows)), key=lambda r: abs(r["at"] - t))
tb = [r["at"] for r in B]
def compare(own, rows, times, seen, name):
    best = None
    for lag in range(0, 500, 20):
        d = []
        for s in seen:
            o = near(rows, times, s["at"] - lag / 1000)
            if abs(o["at"] - s["at"] + lag / 1000) > 0.06: continue
            for i, (x, y) in enumerate(zip(o["r"], s["r"])):
                if x[0] == 1 and y[0] == 0 and x[1] and y[1] and x[9] == y[9]: d.append(sum((x[k] - y[k]) ** 2 for k in (2, 3, 4)) ** 0.5)
        d.sort()
        if d and (best is None or d[len(d) // 2] < best[1]): best = (lag, d[len(d) // 2], d[int(len(d) * 0.95)], d[-1], len(d))
    print("%s: shown %d ms late; position error median %.2f m, 95%% %.2f m, worst %.1f m (%d samples)" % ((name,) + best) if best else name + ": no samples")
compare(None, A, ta, B, "host's robots on the friend's Deck"); compare(None, B, tb, A, "friend's robot on the host's Deck")
n = bad = items = life = guns = 0
for s in B:
    o = near(A, ta, s["at"])
    if o["st"] != "live" or s["st"] != "live": continue
    n += 1; bad += o["tk"] != s["tk"]; items += o["items"] != s["items"]; life += sum(x[1] != y[1] for x, y in zip(o["r"], s["r"])); guns += sum(x[1] and y[1] and x[8] != y[8] for x, y in zip(o["r"], s["r"]))
print("of %d moments: score differed in %d, pickups in %d; robots alive/dead differed %.2f%%, weapon differed %.2f%%" % (n, bad, items, 100 * life / max(1, n * len(B[-1]["r"])), 100 * guns / max(1, n * len(B[-1]["r"]))))
la, lb = [r for r in A if r["st"] in ("over", "done")], [r for r in B if r["st"] in ("over", "done")]
if la and lb: print("final score host %s friend %s; kills/deaths agree: %s" % (la[-1]["tk"], lb[-1]["tk"], [r[5:7] for r in la[-1]["r"]] == [r[5:7] for r in lb[-1]["r"]]))
for k, name in ((10, "legs"), (11, "arms"), (12, "kneeling")): # how often it was so on the host's Deck, on the friend's, and at the same moment on both
    h = f = both = 0
    for s in B:
        o = near(A, ta, s["at"])
        for x, y in zip(o["r"], s["r"]):
            if len(x) > k and len(y) > k and x[1] and y[1] and x[9] == y[9]: h += x[k] > 0; f += y[k] > 0; both += x[k] == y[k] > 0
    print("%s: %d on the host, %d on the friend, the same at once %d" % (name, h, f, both))
