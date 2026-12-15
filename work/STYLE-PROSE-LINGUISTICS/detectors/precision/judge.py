import collections
import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from judgments import ENRICHED, RANDOM  # noqa: E402


def match_random(flag):
    hits = [j for j in RANDOM if j[0] == flag["sid"] and j[1] == flag["check"] and flag["quote"].startswith(j[2])]
    return hits[0] if hits else None


def match_enriched(flag):
    hits = [j for j in ENRICHED if j[0] == flag["check"] and j[1] in flag["sentence"] and flag["quote"].startswith(j[2])]
    return hits[0] if hits else None


def main():
    rnd = json.load(open(os.path.join(HERE, "random_sample.json"), encoding="utf-8"))
    enr = json.load(open(os.path.join(HERE, "enriched_sample.json"), encoding="utf-8"))
    rows, missing = [], []
    for f in rnd["flags"]:
        j = match_random(f)
        if j is None:
            missing.append(("random", f["sid"], f["check"], f["quote"][:60]))
            continue
        rows.append(["random", f["sid"], f["group"], f["type"], f["check"], f["code"], f["sub"], f["quote"][:160],
                     j[3], j[4], j[5]])
    for f in enr:
        j = match_enriched(f)
        if j is None:
            missing.append(("enriched", f["eid"], f["check"], f["quote"][:60]))
            continue
        rows.append(["enriched", f["eid"], f["group"], f["type"], f["check"], f["code"], f["sub"], f["quote"][:160],
                     j[3], j[4], j[5]])
    if missing:
        for m in missing:
            print("UNJUDGED", m)
        sys.exit(1)
    with open(os.path.join(HERE, "judged_flags.csv"), "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["sample", "item", "group", "type", "check", "code", "sub", "quote", "construction_correct",
                    "actionable", "note"])
        w.writerows(rows)

    sentences = collections.Counter((s["group"], s["type"] == "commit_subject") for s in rnd["sample"])
    stat = collections.defaultdict(lambda: [0, 0, 0])
    for r in rows:
        for key in ((r[0], r[4], r[2]), (r[0], r[4], "all"), ("both", r[4], "all")):
            stat[key][0] += 1
            stat[key][1] += r[8]
            stat[key][2] += r[9]
    checks = sorted({r[4] for r in rows})
    table = []
    for c in checks:
        def cell(sample, group):
            n, ok, act = stat.get((sample, c, group), [0, 0, 0])
            return n, ok, act
        rm, ro = cell("random", "maintainer"), cell("random", "ours")
        em, eo = cell("enriched", "maintainer"), cell("enriched", "ours")
        both = cell("both", "all")
        table.append([c, *rm, *ro, *em, *eo, both[0], round(both[1] / both[0], 2) if both[0] else "",
                      round(both[2] / both[0], 2) if both[0] else ""])
    header = ["check", "random_maint_flags", "random_maint_construction_ok", "random_maint_actionable",
              "random_ours_flags", "random_ours_construction_ok", "random_ours_actionable",
              "enriched_maint_flags", "enriched_maint_construction_ok", "enriched_maint_actionable",
              "enriched_ours_flags", "enriched_ours_construction_ok", "enriched_ours_actionable",
              "all_flags", "construction_precision", "actionable_precision"]
    with open(os.path.join(HERE, "precision.csv"), "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(header)
        w.writerows(table)
    lines = ["| Check | Random sample, maintainers (flags: construction ok / actionable) | Random sample, ours | "
             "Enriched, maintainers | Enriched, ours | Construction precision | Actionable precision |",
             "|---|---|---|---|---|---|---|"]
    for t in table:
        lines.append(f"| `{t[0]}` | {t[1]}: {t[2]}/{t[3]} | {t[4]}: {t[5]}/{t[6]} | {t[7]}: {t[8]}/{t[9]} | "
                     f"{t[10]}: {t[11]}/{t[12]} | {t[14]} | {t[15]} |")
    flagged = collections.Counter(r[1] for r in rows if r[0] == "random")
    m_sent = [s for s in rnd["sample"] if s["group"] == "maintainer" and s["type"] != "commit_subject"]
    o_sent = [s for s in rnd["sample"] if s["group"] == "ours" and s["type"] != "commit_subject"]
    m_flags = sum(flagged[s["sid"]] for s in m_sent)
    o_flags = sum(flagged[s["sid"]] for s in o_sent)
    m_hi = sum(1 for r in rows if r[0] == "random" and r[2] == "maintainer" and r[3] != "commit_subject" and r[9])
    o_hi = sum(1 for r in rows if r[0] == "random" and r[2] == "ours" and r[3] != "commit_subject" and r[9])
    summary = (f"Random sample: {len(m_sent)} maintainer and {len(o_sent)} of our sentences, plus 50 commit subjects "
               f"from each group. Flags: {m_flags} on maintainer sentences ({m_hi} actionable), {o_flags} on ours "
               f"({o_hi} actionable). Sentences with no flag: "
               f"{sum(1 for s in m_sent if not flagged[s['sid']])} maintainer, {sum(1 for s in o_sent if not flagged[s['sid']])} ours.")
    with open(os.path.join(HERE, "PRECISION.md"), "w", encoding="utf-8") as fh:
        fh.write("# Detector precision (hand-checked)\n\n" + summary + "\n\n" + "\n".join(lines) + "\n")
    print(summary)
    print("\n".join(lines))


if __name__ == "__main__":
    main()
