#!/usr/bin/python3
"""Commit statistics per repository for the style guides.

Usage: commit_stats.py WORKDIR OUTDIR REPO...
Writes OUTDIR/commits-<repo>.json (per-commit rows) and prints a summary.
Window: --since=2024-12-14 --no-merges; when that window is empty the
all-time history is used instead and the output says so.
"""
import json
import os
import re
import statistics
import subprocess
import sys

SINCE = "2024-12-14"
EXCLUDE_AUTHOR = re.compile(
    r"(qubesos-bot|dependabot|renovate|github-actions|faycalbaklouti|"
    r"hippalectryon|^anon <@>$)", re.I)
AI_BODY = re.compile(r"(Written with AI assistance|Generated with|"
                     r"AI assistance|AI disclosure|AI[- ]assisted|\bCodex\b|"
                     r"\bLLM\b|"
                     r"Co-authored-by:.*(claude|copilot|openai|gpt|anthropic|"
                     r"sisyphus|cursor|devin)|\bClaude\b|\bChatGPT\b|"
                     r"\bCopilot\b)", re.I)
PREFIX = re.compile(
    r"^((?:[\w.@+\-/{}*,]+)(?: [\w.@+\-/{}*,]+)?):\s+(\S)")
TRAILER = re.compile(
    r"^(Fixes|Fix|Resolves|Closes|Close|Related(?: to)?|Relates to|"
    r"Part of|See|Refs?|For|Signed-off-by|Co-authored-by|Co-Authored-By|"
    r"Reviewed-by|Suggested-by|Reported-by|Tested-by|Acked-by|"
    r"Requires|Depends on|Cherry-picked from|\(cherry picked from)\b",
    re.I)
ISSUE_REF = re.compile(
    r"(QubesOS/qubes-issues#\d+|github\.com/QubesOS/qubes-issues/issues/"
    r"\d+|(?<![\w/])#\d+)")
SEP = "\x1e"
FS = "\x1f"


def git(repo, *args):
    return subprocess.run(["git", "-C", repo] + list(args), check=True,
                          capture_output=True, text=True).stdout


def pct(values, p):
    if not values:
        return None
    values = sorted(values)
    k = (len(values) - 1) * p / 100
    f = int(k)
    c = min(f + 1, len(values) - 1)
    return round(values[f] + (values[c] - values[f]) * (k - f), 1)


def collect(repo, since):
    fmt = FS.join(["%H", "%an", "%ae", "%cn", "%ce", "%aI", "%G?", "%s",
                   "%b"]) + SEP
    args = ["log", "--no-merges", "--format=" + fmt]
    if since:
        args.insert(1, "--since=" + since)
    raw = git(repo, *args)
    rows = []
    for rec in raw.split(SEP):
        rec = rec.strip("\n")
        if not rec:
            continue
        parts = rec.split(FS)
        (sha, an, ae, cn, ce, date, sig, subj, body) = parts[:9]
        rows.append(dict(sha=sha, author=an, email=ae, committer=cn,
                         committer_email=ce, date=date,
                         signed=sig not in ("N", ""), subject=subj,
                         body=body))
    return rows


def numstat(repo, sha):
    out = git(repo, "show", "--numstat", "--format=", sha)
    files = 0
    lines = 0
    paths = []
    for line in out.splitlines():
        p = line.split("\t")
        if len(p) != 3:
            continue
        files += 1
        paths.append(p[2])
        if p[0] != "-":
            lines += int(p[0]) + int(p[1])
    return files, lines, paths


def load_excluded_shas():
    path = os.environ.get("EXCLUDE_SHAS")
    if not path:
        return set()
    with open(path) as f:
        return {line.strip() for line in f if line.strip()}


EXCLUDED_SHAS = load_excluded_shas()


def analyse(rows):
    norm = [r for r in rows if not EXCLUDE_AUTHOR.search(
        "%s <%s>" % (r["author"], r["email"])) and not AI_BODY.search(
        r["body"]) and r["sha"][:12] not in EXCLUDED_SHAS]
    res = {"commits_all": len(rows), "commits_norm": len(norm)}
    excluded = [r for r in rows if r not in norm]
    res["excluded"] = sorted({"%s (%s)" % (r["author"], r["sha"][:10])
                              for r in excluded})
    if not norm:
        return res
    authors = {}
    for r in norm:
        authors[r["author"]] = authors.get(r["author"], 0) + 1
    res["authors"] = sorted(authors.items(), key=lambda x: -x[1])
    committers = {}
    for r in norm:
        committers[r["committer"]] = committers.get(r["committer"], 0) + 1
    res["committers"] = sorted(committers.items(), key=lambda x: -x[1])
    lens = [len(r["subject"]) for r in norm]
    res["subject_len_median"] = statistics.median(lens)
    res["subject_len_p90"] = pct(lens, 90)
    res["subject_len_max"] = max(lens)
    res["subject_over_72"] = sum(1 for x in lens if x > 72)
    prefixes = {}
    pref_n = 0
    first_upper = {"prefixed_lower": 0, "prefixed_upper": 0,
                   "plain_lower": 0, "plain_upper": 0}
    for r in norm:
        s = r["subject"]
        m = PREFIX.match(s)
        if m and not s.lower().startswith(("revert", "merge")):
            pref_n += 1
            prefixes[m.group(1)] = prefixes.get(m.group(1), 0) + 1
            first_upper["prefixed_upper" if m.group(2).isupper()
                        else "prefixed_lower"] += 1
        else:
            ch = s[:1]
            first_upper["plain_upper" if ch.isupper() else "plain_lower"] += 1
    res["prefixed_share"] = round(pref_n / len(norm), 3)
    res["prefix_top"] = sorted(prefixes.items(), key=lambda x: -x[1])[:15]
    res["capitalisation"] = first_upper
    res["final_period"] = sum(1 for r in norm
                              if r["subject"].rstrip().endswith("."))
    res["fixup_squash"] = sum(1 for r in norm if re.match(
        r"(fixup!|squash!|amend!)", r["subject"]))
    res["revert"] = sum(1 for r in norm if r["subject"].startswith("Revert"))
    body_lines = []
    has_body = 0
    max_widths = []
    trailers = {}
    issue_forms = {}
    with_issue = 0
    for r in norm:
        lines = [l for l in r["body"].splitlines()]
        prose = [l for l in lines if l.strip() and not TRAILER.match(
            l.strip()) and not re.match(r"^\s*(QubesOS/qubes-issues#\d+|"
                                        r"https?://\S+)\s*$", l)]
        if prose:
            has_body += 1
            body_lines.append(len(prose))
            max_widths.append(max(len(l) for l in prose))
        for l in lines:
            ls = l.strip()
            m = TRAILER.match(ls)
            if m:
                key = m.group(1).lower()
                trailers[key] = trailers.get(key, 0) + 1
        refs = [l.strip() for l in lines if ISSUE_REF.search(l)]
        if refs or ISSUE_REF.search(r["subject"]):
            with_issue += 1
        for l in refs:
            form = re.sub(r"\d+", "N", l)
            form = re.sub(r"QubesOS/qubes-issues#N.*", "QubesOS/qubes-issues#N",
                          form)
            if len(form) > 70:
                form = form[:70] + "..."
            issue_forms[form] = issue_forms.get(form, 0) + 1
    res["with_body"] = has_body
    res["with_body_share"] = round(has_body / len(norm), 3)
    res["body_prose_lines_median"] = (statistics.median(body_lines)
                                      if body_lines else 0)
    res["body_prose_lines_p90"] = pct(body_lines, 90)
    res["body_max_width_median"] = (statistics.median(max_widths)
                                    if max_widths else None)
    res["body_max_width_p90"] = pct(max_widths, 90)
    res["body_wider_than_72"] = sum(1 for w in max_widths if w > 72)
    res["trailers"] = trailers
    res["with_issue_ref"] = with_issue
    res["issue_ref_forms_top"] = sorted(issue_forms.items(),
                                        key=lambda x: -x[1])[:12]
    res["signed"] = sum(1 for r in norm if r["signed"])
    files = [r["files"] for r in norm]
    lines = [r["lines"] for r in norm]
    res["files_per_commit_median"] = statistics.median(files)
    res["files_per_commit_p90"] = pct(files, 90)
    res["lines_per_commit_median"] = statistics.median(lines)
    res["lines_per_commit_p90"] = pct(lines, 90)
    return res


def main():
    work, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    summary = {}
    for name in sys.argv[3:]:
        repo = os.path.join(work, name)
        rows = collect(repo, SINCE)
        window = "since " + SINCE
        if not rows:
            rows = collect(repo, None)
            window = "all time (no commits since %s)" % SINCE
        for r in rows:
            r["files"], r["lines"], r["paths"] = numstat(repo, r["sha"])
        merges = git(repo, "log", "--merges", "--format=%cn|%G?|%s",
                     *([] if window.startswith("all") else
                       ["--since=" + SINCE])).splitlines()
        res = analyse(rows)
        res["window"] = window
        res["merges"] = len(merges)
        res["merges_pr_style"] = sum(1 for m in merges if re.search(
            r"Merge remote-tracking branch 'origin/pr/\d+'", m))
        res["merges_github_button"] = sum(1 for m in merges if re.search(
            r"Merge pull request #\d+", m))
        res["merges_signed"] = sum(1 for m in merges
                                   if m.split("|")[1] not in ("N", ""))
        res["merge_committers"] = sorted(
            {m.split("|")[0] for m in merges})
        ver = git(repo, "log", "--no-merges", "--format=%an|%s",
                  *([] if window.startswith("all") else
                    ["--since=" + SINCE]), "--", "version").splitlines()
        res["version_file_commits"] = len(ver)
        res["version_file_authors"] = sorted({v.split("|")[0] for v in ver})
        res["version_subjects_sample"] = [v.split("|", 1)[1]
                                          for v in ver[:6]]
        summary[name] = res
        with open(os.path.join(outdir, "commits-%s.json" % name), "w") as f:
            json.dump({"window": window, "summary": res,
                       "commits": [{k: v for k, v in r.items()}
                                   for r in rows]}, f, indent=1,
                      ensure_ascii=False)
    with open(os.path.join(outdir, "commit-summary.json"), "w") as f:
        json.dump(summary, f, indent=1, ensure_ascii=False)
    print(json.dumps(summary, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
