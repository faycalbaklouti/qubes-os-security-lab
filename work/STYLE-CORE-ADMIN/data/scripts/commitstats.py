import collections
import csv
import json
import os
import re
import statistics
import subprocess
import sys

W = os.environ.get("REPOS_DIR", "work")
OUT = os.environ.get("OUT_DIR", "data")
SINCE = "2024-12-14"

EXCLUDED_AUTHORS = {"hippalectryon", "anon", "faycalbaklouti", "bhuvan-somisetty"}
BOT_RE = re.compile(r"bot\b|\[bot\]|dependabot|renovate|github-actions|Qubes OS Build", re.I)

PREFIX_RE = re.compile(r"^([A-Za-z0-9_.\-/{},+*@]+): (.+)$")
TRAILER_PATTERNS = {
    "fixes_qubes_issues": re.compile(r"^\s*Fixes:?\s+(QubesOS/qubes-issues#\d+|https://github\.com/QubesOS/qubes-issues/issues/\d+)", re.I | re.M),
    "fixes_any": re.compile(r"^\s*(Fixes|Fix|Closes|Resolves):?\s+\S", re.I | re.M),
    "qubes_issues_ref_any": re.compile(r"QubesOS/qubes-issues#\d+|github\.com/QubesOS/qubes-issues/issues/\d+"),
    "bare_issue_ref_line": re.compile(r"^\s*QubesOS/qubes-issues#\d+\s*$", re.M),
    "related_line": re.compile(r"^\s*(Related|Related to|Part of|See|Ref|Refs):?\s+\S", re.I | re.M),
    "for_line": re.compile(r"^\s*For:\s+\S", re.M),
    "signed_off_by": re.compile(r"^Signed-off-by:", re.M),
    "co_authored_by": re.compile(r"^Co-authored-by:", re.I | re.M),
    "reviewed_by": re.compile(r"^Reviewed-by:", re.M),
    "suggested_by": re.compile(r"^Suggested-by:", re.M),
    "reported_by": re.compile(r"^Reported-by:", re.M),
    "cherry_picked": re.compile(r"\(cherry picked from commit [0-9a-f]+\)"),
}
TRAILER_LINE_RE = re.compile(r"^\s*((Fixes|Fix|Closes|Resolves|Related|Related to|Part of|See|Ref|Refs|For)\b:?\s+\S.*|[A-Z][A-Za-z-]+-by:.*|QubesOS/qubes-issues#\d+\s*|\(cherry picked from commit [0-9a-f]+\))$", re.I)
PAST = re.compile(r"^[a-z]+ed$")
PAST_EXCEPT = {"need", "embed", "feed", "speed", "seed", "shed", "bleed", "proceed", "succeed", "exceed", "red", "bed"}
THIRD = re.compile(r"^[a-z]+[^s]s$")
THIRD_EXCEPT = {"process", "access", "pass", "address", "class", "bias", "alias", "status", "focus", "bus", "less", "miss", "cross", "press", "guess", "this", "its", "is", "various", "us", "always", "tests", "docs", "options", "sources", "needs"}


def run(repo, *args):
    return subprocess.run(["git", "-C", f"{W}/{repo}", *args], capture_output=True, text=True, check=True).stdout


def is_test_path(path):
    return "/tests/" in path or path.startswith("tests/") or path.startswith("tests-data/") or "/test_" in path or path.startswith("test_") or path.endswith("/tests.py") or path.endswith("_test.py")


def pct(values, q):
    if not values:
        return None
    values = sorted(values)
    k = (len(values) - 1) * q
    lo = int(k)
    hi = min(lo + 1, len(values) - 1)
    return round(values[lo] + (values[hi] - values[lo]) * (k - lo), 1)


def commits(repo, since=SINCE, extra_excluded_oids=()):
    sep = "\x1e"
    fmt = sep.join(["%H", "%an", "%ae", "%cn", "%ad", "%s", "%b"]) + "\x1f"
    args = ["log", "--no-merges", "--date=short", f"--format={fmt}"]
    if since:
        args.append(f"--since={since}")
    raw = run(repo, *args)
    rows = []
    for rec in raw.split("\x1f"):
        rec = rec.strip("\n")
        if not rec:
            continue
        sha, an, ae, cn, date, subject, body = rec.split(sep)
        rows.append(dict(sha=sha, author=an, email=ae, committer=cn, date=date, subject=subject, body=body.strip()))
    numstat_args = ["log", "--no-merges", "--numstat", "--format=C %H"]
    if since:
        numstat_args.append(f"--since={since}")
    ns = run(repo, *numstat_args)
    files = collections.defaultdict(list)
    cur = None
    for line in ns.splitlines():
        if line.startswith("C "):
            cur = line[2:].strip()
        elif line.strip() and cur:
            parts = line.split("\t")
            if len(parts) == 3:
                a, d, p = parts
                a = int(a) if a.isdigit() else 0
                d = int(d) if d.isdigit() else 0
                files[cur].append((a, d, p))
    excluded_oids = {o[:12] for o in extra_excluded_oids}
    for r in rows:
        fl = files.get(r["sha"], [])
        r["files"] = len(fl)
        r["test_lines"] = sum(a + d for a, d, p in fl if is_test_path(p))
        r["nontest_lines"] = sum(a + d for a, d, p in fl if not is_test_path(p))
        r["touches_tests"] = any(is_test_path(p) for a, d, p in fl)
        r["touches_nontest"] = any(not is_test_path(p) for a, d, p in fl)
        r["paths"] = [p for a, d, p in fl]
        if BOT_RE.search(r["author"]):
            r["set"] = "bot"
        elif r["author"] in EXCLUDED_AUTHORS or r["sha"][:12] in excluded_oids:
            r["set"] = "excluded-ai-or-ours"
        else:
            r["set"] = "norm"
        m = PREFIX_RE.match(r["subject"])
        r["prefix"] = m.group(1) if m and not r["subject"].startswith(("Revert", "Merge")) else ""
        rest = m.group(2) if r["prefix"] else r["subject"]
        r["first_word"] = re.split(r"[\s:(]", rest.strip(), maxsplit=1)[0]
        r["rest_capitalized"] = bool(rest[:1].isupper())
        r["subject_len"] = len(r["subject"])
        r["trailing_period"] = r["subject"].endswith(".")
        body_lines = [l for l in r["body"].splitlines()]
        prose = [l for l in body_lines if l.strip() and not TRAILER_LINE_RE.match(l)]
        r["body_prose_lines"] = len(prose)
        long_lines = [l for l in prose if len(l) > 72 and "http" not in l and not l.startswith(("    ", "\t"))]
        r["body_over72"] = len(long_lines)
        for k, rx in TRAILER_PATTERNS.items():
            r[k] = bool(rx.search(r["body"]))
        fw = r["first_word"].lower()
        r["mood"] = "past" if PAST.match(fw) and fw not in PAST_EXCEPT else ("third" if THIRD.match(fw) and fw not in THIRD_EXCEPT else "other")
        r["fixup"] = r["subject"].lower().startswith(("fixup!", "squash!", "amend!"))
        r["revert"] = r["subject"].startswith("Revert")
        r["wip"] = bool(re.match(r"^\W*wip\b", r["subject"], re.I))
    return rows


def pr_merges(repo, since=SINCE):
    raw = run(repo, "log", "--merges", f"--since={since}", "--format=%H%x1e%s%x1e%an")
    out = []
    for line in raw.split("\n"):
        if not line:
            continue
        sha, subject, an = line.split("\x1e")
        m = re.match(r"Merge remote-tracking branch 'origin/pr/(\d+)'", subject)
        try:
            count = int(run(repo, "rev-list", "--count", f"{sha}^1..{sha}^2").strip())
            authors = run(repo, "log", "--format=%an", f"{sha}^1..{sha}^2").split("\n")
        except subprocess.CalledProcessError:
            count, authors = None, []
        out.append(dict(sha=sha, subject=subject, merger=an, pr=int(m.group(1)) if m else None, commits=count, authors=sorted({a for a in authors if a})))
    return out


def summarize(rows):
    if not rows:
        return {"count": 0}
    n = len(rows)
    lens = [r["subject_len"] for r in rows]
    pref = [r for r in rows if r["prefix"]]
    pc = collections.Counter(r["prefix"] for r in pref)
    unpref = [r for r in rows if not r["prefix"]]
    body = [r for r in rows if r["body_prose_lines"] > 0]
    s = {
        "count": n,
        "subject_len_median": statistics.median(lens),
        "subject_len_p90": pct(lens, 0.9),
        "subject_len_max": max(lens),
        "subject_over_60_share": round(sum(l > 60 for l in lens) / n, 3),
        "subject_over_72_share": round(sum(l > 72 for l in lens) / n, 3),
        "prefixed_share": round(len(pref) / n, 3),
        "top_prefixes": pc.most_common(25),
        "prefixed_rest_capitalized_share": round(sum(r["rest_capitalized"] for r in pref) / len(pref), 3) if pref else None,
        "unprefixed_capitalized_share": round(sum(r["rest_capitalized"] for r in unpref) / len(unpref), 3) if unpref else None,
        "trailing_period_share": round(sum(r["trailing_period"] for r in rows) / n, 3),
        "mood_past_share": round(sum(r["mood"] == "past" for r in rows) / n, 3),
        "mood_third_person_share": round(sum(r["mood"] == "third" for r in rows) / n, 3),
        "top_first_words": collections.Counter(r["first_word"].lower() for r in rows).most_common(20),
        "with_body_share": round(len(body) / n, 3),
        "body_prose_lines_median_when_present": statistics.median([r["body_prose_lines"] for r in body]) if body else None,
        "body_prose_lines_p90_when_present": pct([r["body_prose_lines"] for r in body], 0.9) if body else None,
        "bodies_with_line_over72_share": round(sum(r["body_over72"] > 0 for r in body) / len(body), 3) if body else None,
        "fixup_commits": sum(r["fixup"] for r in rows),
        "revert_commits": sum(r["revert"] for r in rows),
        "wip_commits": sum(r["wip"] for r in rows),
        "files_changed_median": statistics.median([r["files"] for r in rows]),
        "nontest_lines_median": statistics.median([r["nontest_lines"] for r in rows]),
        "nontest_lines_p75": pct([r["nontest_lines"] for r in rows], 0.75),
        "nontest_lines_p90": pct([r["nontest_lines"] for r in rows], 0.9),
        "touches_tests_share": round(sum(r["touches_tests"] for r in rows) / n, 3),
        "code_commits_also_touching_tests_share": round(sum(r["touches_tests"] for r in rows if r["touches_nontest"]) / max(1, sum(r["touches_nontest"] for r in rows)), 3),
        "authors": collections.Counter(r["author"] for r in rows).most_common(20),
        "committers": collections.Counter(r["committer"] for r in rows).most_common(10),
    }
    for k in TRAILER_PATTERNS:
        s[f"trailer_{k}_share"] = round(sum(r[k] for r in rows) / n, 3)
        s[f"trailer_{k}_count"] = sum(r[k] for r in rows)
    return s


def main():
    repo = sys.argv[1]
    extra = []
    if len(sys.argv) > 2 and sys.argv[2]:
        extra = [o for o in sys.argv[2].split(",") if o]
    rows = commits(repo, extra_excluded_oids=extra)
    merges = pr_merges(repo)
    norm = [r for r in rows if r["set"] == "norm"]
    excluded = [r for r in rows if r["set"] != "norm"]
    pr_counts = [m["commits"] for m in merges if m["pr"] and m["commits"] is not None]
    stats = {
        "repo": repo,
        "head": run(repo, "rev-parse", "HEAD").strip(),
        "window": f"--since={SINCE} --no-merges",
        "all": summarize(rows),
        "norm": summarize(norm),
        "excluded": summarize(excluded),
        "merges": {
            "count": len(merges),
            "pr_merges": sum(1 for m in merges if m["pr"]),
            "mergers": collections.Counter(m["merger"] for m in merges).most_common(5),
            "commits_per_pr_median": statistics.median(pr_counts) if pr_counts else None,
            "commits_per_pr_p90": pct(pr_counts, 0.9),
            "single_commit_pr_share": round(sum(c == 1 for c in pr_counts) / len(pr_counts), 3) if pr_counts else None,
            "squash_or_rebase_evidence": "merge commits 'Merge remote-tracking branch origin/pr/N'",
        },
    }
    with open(f"{OUT}/commit-stats-{repo}.json", "w") as fh:
        json.dump(stats, fh, indent=1, ensure_ascii=False)
    with open(f"{OUT}/commits-{repo}.csv", "w", newline="") as fh:
        cols = ["sha", "date", "author", "committer", "set", "subject", "subject_len", "prefix", "rest_capitalized", "trailing_period", "mood", "body_prose_lines", "body_over72", "files", "nontest_lines", "test_lines", "touches_tests"] + list(TRAILER_PATTERNS)
        w = csv.DictWriter(fh, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        for r in rows:
            w.writerow(r)
    with open(f"{OUT}/merges-{repo}.json", "w") as fh:
        json.dump(merges, fh, indent=1, ensure_ascii=False)
    print(json.dumps({k: stats[k] for k in ("repo", "head")}, ensure_ascii=False))
    for setname in ("norm", "excluded"):
        s = stats[setname]
        print(setname, json.dumps({k: v for k, v in s.items() if k not in ("authors", "committers")}, ensure_ascii=False))
    print("merges", json.dumps(stats["merges"], ensure_ascii=False))


if __name__ == "__main__":
    main()
