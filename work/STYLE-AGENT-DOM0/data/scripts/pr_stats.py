#!/usr/bin/python3
"""PR description and review statistics per repository.

Usage: pr_stats.py PRDIR OUTDIR REPO...
Norm-setting PRs: humans only; bots, our own account and visibly
AI-generated submissions are counted separately and never in the norms.
Visible words use the qubes-description-quality D6 counter (folds, fenced
code and URL targets removed), plus HTML comments.
"""
import collections
import json
import os
import re
import statistics
import sys

SINCE = "2024-12-14"
TEAM = {"marmarek", "marmarta", "piotrbartman", "fepitre", "ben-grande",
        "DemiMarie", "HW42", "SimonGaiser", "guiiix", "woju", "rustybird",
        "andrewdavidwong", "deeplow", "unman", "kennethrrosen", "zpc0",
        "3np", "alimirjamali", "valpackett", "adrelanos"}
CORE = {"marmarek", "marmarta", "piotrbartman", "fepitre", "ben-grande",
        "DemiMarie", "HW42", "SimonGaiser", "guiiix", "woju", "valpackett"}
TEAM = {n.lower() for n in TEAM}
CORE = {n.lower() for n in CORE}
BOTS = re.compile(r"(\[bot\]$|^qubesos-bot$|^codecov|^dependabot|^renovate|"
                  r"^github-actions|^coderabbit|^copilot)", re.I)
OURS = {"faycalbaklouti"}
AI_ACCOUNTS = {"hippalectryon-0"}
AI_BODY = re.compile(
    r"(Written with AI assistance|Generated with \[?Claude|"
    r"Co-Authored-By: (Claude|Copilot|GPT)|\U0001F916|"
    r"generated (by|with|using) (an? )?(AI|LLM|ChatGPT|Copilot|Claude|GPT)|"
    r"AI[- ]assisted|AI[- ]generated|with the help of (an? )?(AI|LLM|"
    r"ChatGPT|Copilot|Claude)|AI disclosure|AI assistance|\bclaude?\b|"
    r"\bopus \d|\bchatgpt\b|\bcopilot\b|\bgemini\b|\bcodex\b|\bLLM\b)",
    re.I)


def visible_words(body):
    t = body or ""
    t = re.sub(r"<!--.*?-->", "", t, flags=re.S)
    t = re.sub(r"<details\b[^>]*>.*?</details>", "", t, flags=re.S | re.I)
    t = re.sub(r"```.*?```", "", t, flags=re.S)
    t = re.sub(r"\]\([^)]+\)", "]", t)
    t = re.sub(r"https?://\S+", "URL", t)
    return len(re.findall(r"\b\w[\w'-]*\b", t))


def pct(values, p):
    if not values:
        return None
    values = sorted(values)
    k = (len(values) - 1) * p / 100
    f = int(k)
    c = min(f + 1, len(values) - 1)
    return round(values[f] + (values[c] - values[f]) * (k - f), 1)


def category(pr):
    a = pr["author"] or "ghost"
    if BOTS.search(a):
        return "bot"
    if a in OURS:
        return "ours"
    if a in AI_ACCOUNTS or AI_BODY.search(pr["body"] or ""):
        return "ai"
    if a.lower() in CORE:
        return "core"
    return "contributor"


def features(body):
    b = body or ""
    stripped = re.sub(r"```.*?```", "", b, flags=re.S)
    return {
        "empty": not b.strip(),
        "headings": bool(re.search(r"(?m)^#{1,6} \S", stripped)),
        "bullets": bool(re.search(r"(?m)^\s*([-*+]|\d+\.) \S", stripped)),
        "bold_bullets": bool(re.search(r"(?m)^\s*[-*] \*\*", stripped)),
        "code_block": "```" in b,
        "details": bool(re.search(r"<details", b, re.I)),
        "image": bool(re.search(r"!\[[^\]]*\]\(|<img\b|user-attachments/"
                                r"assets", b)),
        "issue_fixes": bool(re.search(
            r"(?i)\b(fix(es|ed)?|close[sd]?|resolve[sd]?)\b:?\s+"
            r"(QubesOS/qubes-issues#\d+|https://github\.com/QubesOS/"
            r"qubes-issues/issues/\d+|#\d+)", b)),
        "issue_any": bool(re.search(r"(qubes-issues#\d+|qubes-issues/issues/"
                                    r"\d+|(?<![\w/])#\d+)", b)),
        "test_note": bool(re.search(r"(?i)\b(tested|testing|test(s)? "
                                    r"(pass|run)|verified|reproduc)", b)),
    }


def is_review_text(by, assoc):
    return not BOTS.search(by or "") and (by not in OURS) and (
        by not in AI_ACCOUNTS)


def main():
    prdir, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    allsum = {}
    for repo in sys.argv[3:]:
        path = os.path.join(prdir, repo + ".jsonl")
        prs = [json.loads(l) for l in open(path)]
        rows = []
        review = []
        for pr in prs:
            cat = category(pr)
            f = features(pr["body"])
            row = {k: pr[k] for k in ("number", "url", "title", "author",
                                      "assoc", "state", "merged", "created",
                                      "merged_at", "closed", "additions",
                                      "deletions", "changed_files",
                                      "commit_count")}
            row.update(category=cat, words=visible_words(pr["body"]),
                       title_len=len(pr["title"]), **f)
            row["since_window"] = pr["created"] >= SINCE
            rows.append(row)
            texts = []
            for r in pr.get("reviews", []):
                texts.append(("review:" + r.get("state", ""), r.get("by"),
                              r.get("assoc"), r.get("body", ""), r.get("at")))
            for th in pr.get("threads", []):
                for c in th.get("comments", []):
                    texts.append(("inline:" + th.get("path", ""), c.get("by"),
                                  c.get("assoc"), c.get("body", ""),
                                  c.get("at")))
            for c in pr.get("comments", []):
                texts.append(("comment", c.get("by"), c.get("assoc"),
                              c.get("body", ""), c.get("at")))
            for kind, by, assoc, body, at in texts:
                if not (body or "").strip():
                    continue
                if not is_review_text(by, assoc):
                    continue
                review.append({"pr": pr["number"], "url": pr["url"],
                               "pr_author": pr["author"], "pr_cat": cat,
                               "pr_state": pr["state"], "kind": kind,
                               "by": by, "assoc": assoc,
                               "by_team": (by or "").lower() in TEAM,
                               "at": at,
                               "body": body})
        with open(os.path.join(outdir, "prs-%s.json" % repo), "w") as fh:
            json.dump(rows, fh, indent=1, ensure_ascii=False)
        with open(os.path.join(outdir, "review-%s.jsonl" % repo), "w") as fh:
            for r in review:
                fh.write(json.dumps(r, ensure_ascii=False) + "\n")
        s = {"prs": len(rows),
             "created_range": [min(r["created"] for r in rows),
                               max(r["created"] for r in rows)],
             "by_category_state": collections.Counter(
                 "%s/%s" % (r["category"], r["state"]) for r in rows),
             "excluded": sorted("#%d %s (%s)" % (r["number"], r["author"],
                                                  r["category"])
                                for r in rows
                                if r["category"] in ("bot", "ours", "ai"))}
        for label, sel in (
                ("merged_human", lambda r: r["merged"] and r["category"] in
                 ("core", "contributor")),
                ("merged_core", lambda r: r["merged"] and
                 r["category"] == "core"),
                ("merged_contributor", lambda r: r["merged"] and
                 r["category"] == "contributor"),
                ("merged_human_since", lambda r: r["merged"] and
                 r["category"] in ("core", "contributor") and
                 r["since_window"]),
                ("closed_unmerged_human", lambda r: r["state"] == "CLOSED"
                 and not r["merged"] and r["category"] in
                 ("core", "contributor")),
                ("open_human", lambda r: r["state"] == "OPEN" and
                 r["category"] in ("core", "contributor")),
                ("ours_all", lambda r: r["category"] == "ours"),
                ("ai_all", lambda r: r["category"] == "ai")):
            sub = [r for r in rows if sel(r)]
            if not sub:
                s[label] = {"n": 0}
                continue
            words = [r["words"] for r in sub]
            s[label] = {
                "n": len(sub),
                "words_median": statistics.median(words),
                "words_p75": pct(words, 75),
                "words_p90": pct(words, 90),
                "empty_body": sum(r["empty"] for r in sub),
                "headings": sum(r["headings"] for r in sub),
                "bullets": sum(r["bullets"] for r in sub),
                "bold_bullets": sum(r["bold_bullets"] for r in sub),
                "code_block": sum(r["code_block"] for r in sub),
                "details": sum(r["details"] for r in sub),
                "image": sum(r["image"] for r in sub),
                "issue_fixes": sum(r["issue_fixes"] for r in sub),
                "issue_any": sum(r["issue_any"] for r in sub),
                "test_note": sum(r["test_note"] for r in sub),
                "commits_median": statistics.median(r["commit_count"]
                                                    for r in sub),
                "changed_lines_median": statistics.median(
                    r["additions"] + r["deletions"] for r in sub),
                "title_len_median": statistics.median(r["title_len"]
                                                      for r in sub),
                "authors": collections.Counter(r["author"]
                                               for r in sub).most_common(12),
            }
        rv = collections.Counter("%s(%s)" % (r["by"], "team" if r["by_team"]
                                             else r["assoc"])
                                 for r in review)
        s["review_texts_by"] = rv.most_common(15)
        s["review_texts"] = len(review)
        allsum[repo] = s
        print(json.dumps({repo: s}, indent=1, ensure_ascii=False,
                         default=list))
    prev = {}
    out = os.path.join(outdir, "pr-summary.json")
    if os.path.exists(out):
        prev = json.load(open(out))
    prev.update(json.loads(json.dumps(allsum, default=list)))
    with open(out, "w") as fh:
        json.dump(prev, fh, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
