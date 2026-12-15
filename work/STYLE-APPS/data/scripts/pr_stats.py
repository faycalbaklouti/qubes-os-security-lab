#!/usr/bin/env python3
"""PR description and review statistics from the orchestrator's PR dataset.

Usage: pr_stats.py <repo>...  (reads prs/<repo>.jsonl)
Writes data/prs-<repo>.csv, data/pr-stats.csv (one row per repo) and
readable dumps under tmp/prdump/ (bodies and maintainer review text).

Visible words follow the description skill's D6 counter: <details> folds,
fenced code, HTML comments and URL destinations are removed first.
"""
import csv
import json
import os
import re
import statistics
import sys

BASE = "/srv/lanes/STYLE-APPS"
OUT = os.path.join(BASE, "out/data")
DUMP = os.path.join(BASE, "tmp/prdump")
BOTS = {"qubesos-bot", "dependabot", "dependabot[bot]", "renovate", "renovate[bot]",
        "github-actions", "github-actions[bot]", "codecov", "codecov[bot]",
        "codecov-commenter", "ghost"}
OURS = {"faycalbaklouti"}
AI_ACCOUNTS = {"hippalectryon-0"}
AGENT_STYLE = {"Jayant-kernel", "alex-mazzariol"}
AI_MARKERS = re.compile(r"(?i)written with ai assistance|generated with \[?claude|ai usage disclosure|"
                        r"\bi used (claude|chatgpt|copilot|gemini|an? (ai|llm))\b|"
                        r"co-authored-by: (claude|copilot|sisyphus)|ai[- ]assisted|"
                        r"\bwith the help of (an? )?(ai|llm|claude|chatgpt|copilot)|"
                        r"\b(claude|chatgpt|copilot|gemini) (helped|was used|code)")
TEAM_EXTRA = {"ben-grande", "marmarta", "HW42", "DemiMarie"}


def visible_words(body):
    t = body or ""
    t = re.sub(r"<!--.*?-->", "", t, flags=re.S)
    t = re.sub(r"<details\b[^>]*>.*?</details>", "", t, flags=re.S | re.I)
    t = re.sub(r"```.*?```", "", t, flags=re.S)
    t = re.sub(r"~~~.*?~~~", "", t, flags=re.S)
    t = re.sub(r"\]\([^)]+\)", "]", t)
    t = re.sub(r"https?://\S+", "URL", t)
    return len(re.findall(r"\b\w[\w'-]*\b", t))


def classify(pr):
    a = pr["author"]
    if a in BOTS or a.endswith("[bot]"):
        return "bot"
    if a in OURS:
        return "ours"
    if a in AI_ACCOUNTS or AI_MARKERS.search(pr.get("body") or ""):
        return "ai"
    if a in AGENT_STYLE:
        return "agent-style"
    if pr.get("assoc") in ("MEMBER", "OWNER") or a in TEAM_EXTRA:
        return "team"
    return "human"


def is_team(login, assoc):
    return assoc in ("MEMBER", "OWNER") or login in TEAM_EXTRA


def issue_ref(body, commits):
    text = (body or "") + "\n" + "\n".join((c.get("body") or "") for c in commits)
    kinds = []
    if re.search(r"(?i)\b(fixes|fixed|closes|resolves)\b:?\s+(QubesOS/qubes-issues#\d+|https://github\.com/QubesOS/qubes-issues/issues/\d+)", text):
        kinds.append("fixes-qubes-issues")
    elif re.search(r"QubesOS/qubes-issues#\d+|github\.com/QubesOS/qubes-issues/issues/\d+", text):
        kinds.append("mentions-qubes-issues")
    if re.search(r"(?i)\b(fixes|closes|resolves)\s+#\d+", text):
        kinds.append("fixes-local")
    return "+".join(kinds) or "none"


def pct(vals, p):
    if not vals:
        return None
    vals = sorted(vals)
    k = (len(vals) - 1) * p
    f = int(k)
    c = min(f + 1, len(vals) - 1)
    return round(vals[f] + (vals[c] - vals[f]) * (k - f), 1)


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(DUMP, exist_ok=True)
    summary = []
    for repo in sys.argv[1:]:
        path = os.path.join(BASE, "prs", f"{repo}.jsonl")
        prs = [json.loads(l) for l in open(path) if l.strip()]
        rows = []
        dump_bodies = []
        dump_review = []
        for pr in prs:
            cls = classify(pr)
            body = pr.get("body") or ""
            team_msgs = []
            for r in pr.get("reviews") or []:
                if r.get("body") and is_team(r["by"], r.get("assoc")) and r["by"] != pr["author"]:
                    team_msgs.append(("review/" + r.get("state", ""), r["by"], r.get("at", ""), r["body"]))
            for th in pr.get("threads") or []:
                for c in th.get("comments") or []:
                    if is_team(c["by"], c.get("assoc")) and c["by"] != pr["author"]:
                        team_msgs.append(("inline:" + (th.get("path") or ""), c["by"], c.get("at", ""), c["body"]))
            for c in pr.get("comments") or []:
                if is_team(c["by"], c.get("assoc")) and c["by"] != pr["author"] and c["by"] not in BOTS:
                    team_msgs.append(("comment", c["by"], c.get("at", ""), c["body"]))
            row = {
                "repo": repo, "number": pr["number"], "url": pr["url"], "state": pr["state"],
                "merged": pr["merged"], "author": pr["author"], "assoc": pr.get("assoc"),
                "class": cls, "created": pr["created"][:10],
                "merged_at": (pr.get("merged_at") or "")[:10],
                "merged_by": pr.get("merged_by"),
                "additions": pr.get("additions"), "deletions": pr.get("deletions"),
                "changed_files": pr.get("changed_files"), "commit_count": pr.get("commit_count"),
                "visible_words": visible_words(body),
                "body_chars": len(body),
                "empty_body": int(not body.strip()),
                "headings": len(re.findall(r"(?m)^#{1,6}\s", body)),
                "bullets": len(re.findall(r"(?m)^\s*[-*]\s+\S", body)),
                "details": len(re.findall(r"(?i)<details", body)),
                "code_blocks": len(re.findall(r"```", body)) // 2,
                "issue_ref": issue_ref(body, pr.get("commits") or []),
                "test_note": int(bool(re.search(r"(?i)\b(tested|test(ed)? (on|in|with)|i('ve| have) tested|verified|works (on|in|for))\b", body))),
                "n_reviews": len(pr.get("reviews") or []),
                "n_inline": sum(len(t.get("comments") or []) for t in pr.get("threads") or []),
                "n_comments": len(pr.get("comments") or []),
                "team_msgs": len(team_msgs),
                "labels": ";".join(l if isinstance(l, str) else l.get("name", "") for l in pr.get("labels") or []),
                "title": pr["title"],
            }
            rows.append(row)
            dump_bodies.append(
                f"===== #{pr['number']} [{pr['state']}{' merged' if pr['merged'] else ''}] {cls} "
                f"{pr['author']} ({pr.get('assoc')}) {pr['created'][:10]} +{pr.get('additions')}/-{pr.get('deletions')} "
                f"words={row['visible_words']}\nTITLE: {pr['title']}\nURL: {pr['url']}\n"
                + "COMMITS: " + " | ".join(c.get("subject", "") for c in (pr.get("commits") or [])) + "\n"
                + body.strip() + "\n")
            if team_msgs:
                dump_review.append(
                    f"===== #{pr['number']} [{pr['state']}{' merged' if pr['merged'] else ''}] by {pr['author']} ({cls}): {pr['title']}\nURL: {pr['url']}\n"
                    + "\n".join(f"--- {k} {by} {at[:10]}\n{b.strip()}" for k, by, at, b in team_msgs) + "\n")
        with open(os.path.join(OUT, f"prs-{repo}.csv"), "w", newline="") as fh:
            wr = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
            wr.writeheader()
            wr.writerows(rows)
        with open(os.path.join(DUMP, f"{repo}-bodies.txt"), "w") as fh:
            fh.write("\n".join(dump_bodies))
        with open(os.path.join(DUMP, f"{repo}-reviews.txt"), "w") as fh:
            fh.write("\n".join(dump_review))
        norm = [r for r in rows if r["class"] in ("team", "human")]
        merged = [r for r in norm if r["merged"]]
        merged_human = [r for r in merged if r["class"] == "human"]
        merged_team = [r for r in merged if r["class"] == "team"]
        closed = [r for r in norm if r["state"] == "CLOSED" and not r["merged"]]
        def words(rs):
            w = [r["visible_words"] for r in rs]
            return (statistics.median(w) if w else None, pct(w, 0.75))
        mw, m75 = words(merged)
        hw, h75 = words(merged_human)
        tw, t75 = words(merged_team)
        cw, c75 = words(closed)
        recent = [r for r in merged if r["created"] >= "2024-12-14"]
        rw, r75 = words(recent)
        s = {
            "repo": repo, "prs": len(rows),
            "first_created": min(r["created"] for r in rows),
            "last_created": max(r["created"] for r in rows),
            "class_counts": json.dumps({c: sum(1 for r in rows if r["class"] == c) for c in ("team", "human", "agent-style", "ai", "ours", "bot")}),
            "merged_norm": len(merged), "merged_team": len(merged_team), "merged_human": len(merged_human),
            "closed_unmerged_norm": len(closed),
            "open_norm": sum(1 for r in norm if r["state"] == "OPEN"),
            "words_median_merged": mw, "words_p75_merged": m75,
            "words_median_merged_team": tw, "words_p75_merged_team": t75,
            "words_median_merged_human": hw, "words_p75_merged_human": h75,
            "words_median_merged_since_2024_12_14": rw, "words_p75_merged_since_2024_12_14": r75,
            "merged_since_2024_12_14": len(recent),
            "words_median_closed_unmerged": cw,
            "empty_body_share_merged": round(sum(r["empty_body"] for r in merged) / len(merged), 3) if merged else None,
            "headings_share_merged": round(sum(1 for r in merged if r["headings"]) / len(merged), 3) if merged else None,
            "bullets_share_merged": round(sum(1 for r in merged if r["bullets"]) / len(merged), 3) if merged else None,
            "details_share_merged": round(sum(1 for r in merged if r["details"]) / len(merged), 3) if merged else None,
            "code_share_merged": round(sum(1 for r in merged if r["code_blocks"]) / len(merged), 3) if merged else None,
            "issue_ref_share_merged": round(sum(1 for r in merged if r["issue_ref"] != "none") / len(merged), 3) if merged else None,
            "test_note_share_merged": round(sum(r["test_note"] for r in merged) / len(merged), 3) if merged else None,
            "merged_single_commit_share": round(sum(1 for r in merged if r["commit_count"] == 1) / len(merged), 3) if merged else None,
            "merged_by": json.dumps(dict(sorted({r["merged_by"]: sum(1 for x in merged if x["merged_by"] == r["merged_by"]) for r in merged}.items()))),
        }
        summary.append(s)
        print(json.dumps(s))
    out_csv = os.path.join(OUT, "pr-stats.csv")
    existing = []
    if os.path.exists(out_csv):
        with open(out_csv) as fh:
            existing = [r for r in csv.DictReader(fh) if r["repo"] not in {s["repo"] for s in summary}]
    with open(out_csv, "w", newline="") as fh:
        wr = csv.DictWriter(fh, fieldnames=list(summary[0].keys()))
        wr.writeheader()
        wr.writerows(existing + summary)


if __name__ == "__main__":
    main()
