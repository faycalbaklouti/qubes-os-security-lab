#!/usr/bin/env python3
"""Commit statistics per repository (window: since 2024-12-14, no merges).

Writes data/commits-<repo>.json, data/commit-stats.csv and data/commits-all.csv
under the lane scratch dir.
"""
import csv
import json
import os
import re
import statistics
import subprocess
import sys
from collections import Counter

WORK = "/srv/lanes/STYLE-APPS/work"
OUT = "/srv/lanes/STYLE-APPS/out/data"
SINCE = "2024-12-14"
REPOS = sys.argv[1:]

SEP = "\x1e"
FMT = SEP.join(["%H", "%an", "%ae", "%cn", "%ce", "%aI", "%cI", "%P", "%s", "%b"]) + "\x1f"

PREFIX_RE = re.compile(r"^([A-Za-z0-9_.+/*{}, -]{1,40}?):\s+\S")
TRAILER_RE = re.compile(r"^([A-Z][A-Za-z-]+): .+$")
ISSUE_RE = re.compile(r"(?i)\b(fixes|fixed|fix|closes|close|resolves|related(?: to)?|see|ref|for)?:?\s*"
                      r"(QubesOS/qubes-issues#\d+|https://github\.com/QubesOS/qubes-issues/issues/\d+|#\d+)")
BOTS = {"qubesos-bot", "dependabot[bot]", "renovate[bot]", "github-actions[bot]"}


def pct(vals, p):
    if not vals:
        return None
    vals = sorted(vals)
    k = (len(vals) - 1) * p
    f = int(k)
    c = min(f + 1, len(vals) - 1)
    return round(vals[f] + (vals[c] - vals[f]) * (k - f), 1)


def git(repo, *args):
    return subprocess.run(["git", "-C", os.path.join(WORK, repo)] + list(args),
                          capture_output=True, text=True, check=True).stdout


def parse(raw):
    out = []
    for rec in raw.split("\x1f"):
        rec = rec.strip("\n")
        if not rec.strip():
            continue
        f = rec.split(SEP)
        if len(f) < 10:
            continue
        h, an, ae, cn, ce, ad, cd, parents, subj, body = f[:10]
        out.append(dict(hash=h, author=an, author_email=ae, committer=cn,
                        committer_email=ce, adate=ad, cdate=cd,
                        nparents=len(parents.split()), subject=subj,
                        body=body.strip("\n")))
    return out


def classify_subject(s):
    m = PREFIX_RE.match(s)
    if s.lower().startswith("version ") or re.match(r"^version \d", s):
        return "version-bump", None
    if s.startswith("Merge "):
        return "merge", None
    if s.lower().startswith(("fixup!", "squash!")):
        return "fixup", None
    if m and not re.match(r"^(https?|Revert)$", m.group(1)):
        return "prefixed", m.group(1).strip()
    if s.startswith("Revert "):
        return "revert", None
    return "plain", None


def stats(commits):
    n = len(commits)
    if n == 0:
        return {"count": 0}
    subj_len = [len(c["subject"]) for c in commits]
    kinds = Counter()
    prefixes = Counter()
    first_upper = 0
    first_alpha = 0
    period = 0
    has_body = 0
    body_lines = []
    long_body_line = 0
    trailers = Counter()
    issue_refs = Counter()
    authors = Counter()
    committers = Counter()
    imperative_guess = 0
    for c in commits:
        s = c["subject"]
        k, p = classify_subject(s)
        kinds[k] += 1
        if p:
            prefixes[p] += 1
        rest = s[len(p) + 1:].strip() if p else s
        if rest and rest[0].isalpha():
            first_alpha += 1
            if rest[0].isupper():
                first_upper += 1
        if s.rstrip().endswith("."):
            period += 1
        b = c["body"]
        lines = [l for l in b.split("\n")] if b else []
        content = [l for l in lines if l.strip() and not TRAILER_RE.match(l.strip())]
        for l in lines:
            m = TRAILER_RE.match(l.strip())
            if m:
                trailers[m.group(1)] += 1
        if content:
            has_body += 1
            body_lines.append(len(content))
            if any(len(l) > 72 for l in content if not l.startswith(("    ", "\t", "http"))):
                long_body_line += 1
        for m in ISSUE_RE.finditer(b or ""):
            word = (m.group(1) or "").lower()
            target = m.group(2)
            kind = "QubesOS/qubes-issues#N" if "qubes-issues" in target else "#N"
            issue_refs[f"{word or '(bare)'} {kind}"] += 1
        authors[c["author"]] += 1
        committers[c["committer"]] += 1
        w = rest.split()[0].lower() if rest.split() else ""
        if w and not w.endswith(("ed", "ing", "s")) or w in ("fixes",):
            imperative_guess += 1
    res = {
        "count": n,
        "subject_len_median": statistics.median(subj_len),
        "subject_len_p90": pct(subj_len, 0.9),
        "subject_len_max": max(subj_len),
        "kinds": dict(kinds.most_common()),
        "kind_share": {k: round(v / n, 3) for k, v in kinds.most_common()},
        "top_prefixes": prefixes.most_common(15),
        "first_word_upper_share": round(first_upper / first_alpha, 3) if first_alpha else None,
        "subject_period_share": round(period / n, 3),
        "body_share": round(has_body / n, 3),
        "body_lines_median": statistics.median(body_lines) if body_lines else 0,
        "body_lines_p90": pct(body_lines, 0.9) if body_lines else 0,
        "bodies_with_line_over_72": long_body_line,
        "trailers": dict(trailers.most_common()),
        "issue_refs": dict(issue_refs.most_common()),
        "authors": authors.most_common(),
        "committers": committers.most_common(),
    }
    return res


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    allrows = []
    for repo in REPOS:
        raw_win = git(repo, "log", "--no-merges", f"--since={SINCE}", f"--format={FMT}")
        raw_merges = git(repo, "log", "--merges", f"--since={SINCE}", f"--format={FMT}")
        raw_last = git(repo, "log", "--no-merges", "-n", "150", f"--format={FMT}")
        head = git(repo, "rev-parse", "HEAD").strip()
        win = parse(raw_win)
        merges = parse(raw_merges)
        last = parse(raw_last)
        human = [c for c in win if c["author"] not in BOTS]
        merge_subj = Counter(re.sub(r"\d+", "N", m["subject"]) for m in merges)
        merge_committers = Counter(m["committer"] for m in merges)
        data = {
            "repo": repo,
            "head": head,
            "window_since": SINCE,
            "window_nomerge": stats(win),
            "window_merges": {"count": len(merges),
                              "subject_shapes": merge_subj.most_common(8),
                              "committers": merge_committers.most_common()},
            "last150_nomerge": stats(last),
            "last150_range": [last[-1]["adate"] if last else None, last[0]["adate"] if last else None],
            "window_subjects": [[c["hash"][:10], c["author"], c["subject"]] for c in win],
        }
        with open(os.path.join(OUT, f"commits-{repo}.json"), "w") as fh:
            json.dump(data, fh, indent=1)
        w = data["window_nomerge"]
        l = data["last150_nomerge"]
        rows.append({
            "repo": repo, "head": head[:12],
            "window_commits": w.get("count", 0),
            "window_merges": len(merges),
            "subj_median": w.get("subject_len_median"), "subj_p90": w.get("subject_len_p90"),
            "prefixed_share": w.get("kind_share", {}).get("prefixed"),
            "version_bump_share": w.get("kind_share", {}).get("version-bump"),
            "plain_share": w.get("kind_share", {}).get("plain"),
            "upper_first_share": w.get("first_word_upper_share"),
            "period_share": w.get("subject_period_share"),
            "body_share": w.get("body_share"),
            "body_lines_median": w.get("body_lines_median"),
            "top_prefixes": "; ".join(f"{p}={c}" for p, c in w.get("top_prefixes", [])[:6]),
            "trailers": "; ".join(f"{k}={v}" for k, v in w.get("trailers", {}).items()),
            "issue_refs": "; ".join(f"{k}={v}" for k, v in w.get("issue_refs", {}).items()),
            "authors": "; ".join(f"{a}={c}" for a, c in w.get("authors", [])[:6]),
            "last150_commits": l.get("count", 0),
            "last150_from": data["last150_range"][0],
            "last150_subj_median": l.get("subject_len_median"),
            "last150_subj_p90": l.get("subject_len_p90"),
            "last150_prefixed_share": l.get("kind_share", {}).get("prefixed"),
            "last150_body_share": l.get("body_share"),
        })
        for c in win:
            k, p = classify_subject(c["subject"])
            allrows.append({"repo": repo, "hash": c["hash"][:12], "author": c["author"],
                            "committer": c["committer"], "date": c["adate"][:10],
                            "subject_len": len(c["subject"]), "kind": k, "prefix": p or "",
                            "subject": c["subject"],
                            "body_lines": len([x for x in c["body"].split("\n") if x.strip()]) if c["body"] else 0})
    with open(os.path.join(OUT, "commit-stats.csv"), "w", newline="") as fh:
        wr = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        wr.writeheader()
        wr.writerows(rows)
    with open(os.path.join(OUT, "commits-window.csv"), "w", newline="") as fh:
        wr = csv.DictWriter(fh, fieldnames=list(allrows[0].keys()))
        wr.writeheader()
        wr.writerows(allrows)
    for r in rows:
        print(json.dumps(r))


if __name__ == "__main__":
    main()
