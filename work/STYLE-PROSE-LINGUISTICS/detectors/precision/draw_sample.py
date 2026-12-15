import gzip
import json
import random
import sys

sys.path.insert(0, sys.argv[4])

import detectors  # noqa: E402

PLAN = {"description": ("pr_description", "issue_body"), "commit_body": ("commit_body",),
        "conversation": ("review_comment", "pr_reply", "issue_comment")}
QUOTA = {"maintainer": {"description": 15, "commit_body": 15, "conversation": 20},
         "ours": {"description": 20, "commit_body": 15, "conversation": 15}}


def locate(raw, orig):
    probe = orig[:80]
    i = raw.find(probe)
    if i < 0:
        return None
    return i, i + len(orig)


def main():
    sent_path, texts_path, units_path, _, out_path = sys.argv[1:6]
    rnd = random.Random(20261214)
    pools = {}
    with gzip.open(sent_path, "rt", encoding="utf-8") as f:
        for line in f:
            r = json.loads(line)
            if r["group"] not in QUOTA or r["w"] < 3:
                continue
            for pool, types in PLAN.items():
                if r["type"] in types:
                    pools.setdefault((r["group"], pool), []).append(r)
    picked = []
    for group, quota in QUOTA.items():
        for pool, n in quota.items():
            picked.extend(rnd.sample(pools[(group, pool)], n))
    wanted = {r["id"] for r in picked}
    units = {}
    with open(units_path, encoding="utf-8") as f:
        for line in f:
            u = json.loads(line)
            if u["id"] in wanted:
                units[u["id"]] = u
    sample, flags = [], []
    for r in picked:
        sid = f"{r['group'][0]}{len(sample) + 1:03d}"
        u = units[r["id"]]
        orig = r["orig"].strip()
        where = locate(u["raw"], orig)
        sample.append({"sid": sid, "group": r["group"], "type": r["type"], "url": r["url"], "text": orig,
                       "context": "full text" if where else "sentence only"})
        if where:
            found = detectors.detect_all(u["raw"], kind=u["kind"], text_type=u["type"])
            found = [w for w in found if w.start < where[1] and w.end > where[0]]
        else:
            found = detectors.detect_all(orig, kind=u["kind"], text_type=u["type"])
        for w in found:
            flags.append({"sid": sid, "group": r["group"], "type": r["type"], "check": w.check, "code": w.code,
                          "sub": w.sub, "quote": w.quote})
    subjects = {"maintainer": [], "ours": []}
    with open(texts_path, encoding="utf-8") as f:
        for line in f:
            t = json.loads(line)
            if t["type"] == "commit_subject" and t["group"] in subjects:
                subjects[t["group"]].append(t)
    for group in subjects:
        for t in rnd.sample(subjects[group], 50):
            sid = f"{group[0]}s{len(sample) + 1:03d}"
            sample.append({"sid": sid, "group": group, "type": "commit_subject", "url": t["url"], "text": t["subject"],
                           "context": "subject"})
            for w in detectors.commit_subject(t["subject"]):
                flags.append({"sid": sid, "group": group, "type": "commit_subject", "check": w.check, "code": w.code,
                              "sub": w.sub, "quote": w.quote})
    json.dump({"sample": sample, "flags": flags}, open(out_path, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print(len(sample), "items,", len(flags), "flags,", sum(1 for s in sample if s["context"] == "sentence only"),
          "located by sentence only")


if __name__ == "__main__":
    main()
