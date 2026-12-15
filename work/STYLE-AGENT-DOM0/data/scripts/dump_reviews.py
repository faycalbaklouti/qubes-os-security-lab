#!/usr/bin/python3
import json
import re
import sys

TEAM = {"marmarek", "marmarta", "piotrbartman", "fepitre", "ben-grande",
        "DemiMarie", "HW42", "SimonGaiser", "guiiix", "woju", "rustybird",
        "andrewdavidwong", "deeplow", "unman", "alimirjamali",
        "valpackett", "adrelanos"}
TEAM = {n.lower() for n in TEAM}


def clean(text, n):
    t = (text or "").replace("\r", "")
    t = re.sub(r"(?m)^>.*$", "", t)
    t = re.sub(r"On .{10,80} wrote:", "", t)
    t = re.sub(r"\n\s*\n+", " // ", t)
    t = t.replace("\n", " ")
    return t.strip()[:n]


def main():
    data, prfile, mode = sys.argv[1], sys.argv[2], sys.argv[3]
    width = int(sys.argv[4]) if len(sys.argv) > 4 else 360
    prs = {}
    for line in open(prfile):
        x = json.loads(line)
        prs[x["number"]] = x
    if mode == "reviews":
        last = None
        for line in open(data):
            r = json.loads(line)
            if (r["by"] or "").lower() not in TEAM or (
                    r["by"] == r["pr_author"]):
                continue
            body = clean(r["body"], width)
            if len(body) < 25:
                continue
            if r["pr"] != last:
                p = prs[r["pr"]]
                print("=== #%d %s [%s %s] %s" % (
                    r["pr"], p["title"][:70], p["author"], r["pr_cat"],
                    "MERGED" if p["merged"] else p["state"]))
                last = r["pr"]
            print("  %s %s %s: %s" % (r["at"][:10], r["kind"][:30], r["by"],
                                      body))
    elif mode == "bodies":
        rows = json.load(open(data))
        for r in rows:
            if not r["merged"] or r["category"] not in ("core",
                                                         "contributor"):
                continue
            p = prs[r["number"]]
            print("=== #%d [%s] w=%d c=%d +%d-%d %s | %s" % (
                r["number"], r["author"], r["words"], r["commit_count"],
                r["additions"], r["deletions"], r["created"][:10],
                p["title"]))
            print("   " + clean(p["body"], width))


if __name__ == "__main__":
    main()
