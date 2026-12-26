"""Puts the real files into the guide:  python3 -I tools/guide.py COSTFILE > ../../docs/realism-guide.md"""
import re, sys, pathlib
here = pathlib.Path(__file__).resolve().parent.parent
rows = [re.match(r"COST (.+?)\s+([\d.]+) ms\s+\(from ([\d.]+) to ([\d.]+)\)", l) for l in open(sys.argv[1])]
cost = "| What | GPU time | Lowest to highest of 4 or 5 runs |\n|---|---|---|\n" + "\n".join("| %s | **%s ms** | %s to %s |" % (m[1][0].upper() + m[1][1:], m[2], m[3], m[4]) for m in rows if m)
def put(m):
    if m[1] == "cost": return cost
    return "```%s\n%s\n```" % ("gdscript" if m[1].endswith(".gd") else "glsl", (here / m[1]).read_text().rstrip())
print(re.sub(r"\{\{(.+?)\}\}", put, (here / "tools/guide.md").read_text()).rstrip())
