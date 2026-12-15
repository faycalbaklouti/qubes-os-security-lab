import gzip
import json
import random
import sys

sys.path.insert(0, sys.argv[3])

import detectors  # noqa: E402

TARGETS = {
    "light_verb": lambda c: c.startswith("W3:"),
    "hedge": lambda c: c == "W4:stack" or c.startswith("W4:impersonal:it seems that") or c.startswith("W4:impersonal:it appears that") or c == "W4:adv:potentially",
    "intensifier": lambda c: c.startswith(("W5:puffery:", "W5:ai_vocab:", "W5:formal:")),
    "discourse_marker": lambda c: c.startswith("W6:formal:"),
    "vague_quantifier": lambda c: c in ("W8:q:several", "W8:q:various", "W8:q:multiple", "W8:q:numerous", "W8:q:a number of"),
    "cleft_existential": lambda c: c in ("S9:it_cleft", "S9:wh_cleft", "S9:existential_rel") or c.startswith("S9:extraposition:"),
    "noun_stack": lambda c: c == "S10:common4+",
    "nominalization": lambda c: c in ("W2:dense", "W2:subject_of_light_predicate"),
    "phatic": lambda c: c.startswith("T5:opener") or c.startswith("T5:closer"),
    "self_reference": lambda c: c == "T6:self_reference",
    "possessive": lambda c: c.startswith("W12:"),
    "heavy_subject": lambda c: c.startswith("S2:"),
    "framing_opener": lambda c: c.startswith("T1:"),
    "unclear_anaphora": lambda c: c.endswith(":unclear") and c.startswith("W7:"),
}
PER_GROUP = 5


def main():
    sent_path, units_path, _, out_path = sys.argv[1:5]
    rnd = random.Random(7)
    cands = {(name, g): [] for name in TARGETS for g in ("maintainer", "ours")}
    with gzip.open(sent_path, "rt", encoding="utf-8") as f:
        for line in f:
            r = json.loads(line)
            if r["group"] not in ("maintainer", "ours") or r["type"] == "documentation":
                continue
            for name, pred in TARGETS.items():
                if any(pred(c) for c in r["codes"]) or (name == "heavy_subject" and r["sw"] >= 8) or (
                        name == "possessive" and "'s" in r["orig"]) or (name == "framing_opener" and r["k"] == 0
                                                                         and r["type"] in ("pr_description", "commit_body")):
                    cands[(name, r["group"])].append(r)
    picked = {}
    for key, rows in cands.items():
        rnd.shuffle(rows)
        picked[key] = rows[:60]
    wanted = {r["id"] for rows in picked.values() for r in rows}
    units = {}
    with open(units_path, encoding="utf-8") as f:
        for line in f:
            u = json.loads(line)
            if u["id"] in wanted:
                units[u["id"]] = u
    det_fn = {d.__name__: d for d in detectors.PROSE_DETECTORS}
    by_check = {}
    for d in detectors.PROSE_DETECTORS:
        probe = d("Probe sentence.")
        by_check[d.__name__] = d
    out = []
    for (name, group), rows in picked.items():
        got = 0
        for r in rows:
            if got >= PER_GROUP:
                break
            u = units[r["id"]]
            probe = r["orig"].strip()[:80]
            i = u["raw"].find(probe)
            if i < 0:
                continue
            span = (i, i + len(r["orig"].strip()))
            found = [w for w in detectors.detect_all(u["raw"], kind=u["kind"], text_type=u["type"])
                     if w.check == name and w.start < span[1] and w.end > span[0]]
            if not found:
                continue
            w = found[0]
            got += 1
            out.append({"eid": f"E{len(out) + 1:03d}", "check": name, "group": group, "type": u["type"], "url": u["url"],
                        "sentence": r["orig"].strip()[:500], "code": w.code, "sub": w.sub, "quote": w.quote,
                        "preceding": u["raw"][max(0, i - 300):i] if name == "unclear_anaphora" else ""})
    json.dump(out, open(out_path, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print(len(out), "enriched flags")


if __name__ == "__main__":
    main()
