import collections
import csv
import json
import math
import os
import re
import sys

import prsfeat
import prsreview

DATA = sys.argv[1]
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)

prs = prsfeat.load(DATA)
maint, role = prsfeat.roles(prs)
F = [prsfeat.features(p, role, maint) for p in prs]
C = [c for p in prs for c in prsfeat.commit_features(p, role)]
MC = prsreview.maintainer_comments(prs, maint, role)
AR = prsreview.author_replies(prs, maint, role)
SEC = prsreview.security_prs(prs, role)


def norm(f):
    return f["role"] in ("maintainer", "regular") and not f["ai"]


def pct(n, d):
    return round(100 * n / d) if d else 0


def q3(xs):
    return prsfeat.quantiles(xs)


OUR_EXTRA = 30


def balanced_quantiles(rows, qs=(0.75, 0.9)):
    """Quantiles of visible words where no author carries more than a third of the weight."""
    rows = [r for r in rows if not r["empty"]]
    if not rows:
        return [None for _ in qs]
    per = collections.Counter(r["author"] for r in rows)
    cap = max(5.0, len(rows) / 3.0)
    pts = sorted((r["vis_words"], min(1.0, cap / per[r["author"]])) for r in rows)
    total = sum(w for _, w in pts)
    out = []
    for q in qs:
        acc = 0.0
        for v, w in pts:
            acc += w
            if acc >= q * total:
                out.append(v)
                break
    return out


def up10(x):
    return int(math.ceil(x / 10.0) * 10) if x is not None else None


def desc_stats(rows):
    n = len(rows)
    vw = [r["vis_words"] for r in rows]
    ne = [r["vis_words"] for r in rows if not r["empty"]]
    return {
        "n": n,
        "empty_pct": pct(sum(r["empty"] for r in rows), n),
        "vis": q3(vw),
        "vis_nonempty": q3(ne),
        "n_nonempty": len(ne),
        "headings_pct": pct(sum(r["n_headings"] > 0 or r["n_bold_heads"] > 0 for r in rows), n),
        "lists_pct": pct(sum((r["n_bullets"] + r["n_numbered"]) > 0 for r in rows), n),
        "checkbox_pct": pct(sum(r["n_checkboxes"] > 0 for r in rows), n),
        "table_pct": pct(sum(r["has_table"] for r in rows), n),
        "folds_pct": pct(sum(r["n_details"] > 0 for r in rows), n),
        "code_pct": pct(sum(r["n_code_blocks"] > 0 for r in rows), n),
        "images_pct": pct(sum(r["n_images"] > 0 for r in rows), n),
        "videos_pct": pct(sum(r["n_videos"] > 0 for r in rows), n),
        "issue_pct": pct(sum(bool(r["issues"]) for r in rows), n),
        "fixes_kw_pct": pct(sum(r["kw_fix"] for r in rows), n),
        "body_is_commit_pct": pct(sum(r["body_is_commit_body"] for r in rows), n),
        "test_any_pct": pct(sum(r["test"] != "none" for r in rows), n),
        "test": {k: pct(v, n) for k, v in collections.Counter(r["test"] for r in rows).most_common()},
        "untested_note_pct": pct(sum(r["untested_note"] for r in rows), n),
        "em_dash_pct": pct(sum(r["em_dashes"] > 0 for r in rows), n),
        "bold_label_bullets_pct": pct(sum(r["n_bold_label_bullets"] > 0 for r in rows), n),
        "title_len": q3([r["title_len"] for r in rows]),
        "title_prefix_pct": pct(sum(r["title_prefix"] for r in rows), n),
        "commits_1_pct": pct(sum((r["commit_count"] or 0) == 1 for r in rows), n),
        "merge_days": q3([r["merge_days"] for r in rows if r["merge_days"] is not None]),
        "first_maint_h": q3([r["first_maint_h"] for r in rows if r["first_maint_h"] is not None]),
    }


GROUPS = [
    ("Maintainers and regular contributors, merged (the norm set)", lambda f: norm(f) and f["merged"]),
    ("  maintainers, merged", lambda f: f["role"] == "maintainer" and not f["ai"] and f["merged"]),
    ("  regular contributors, merged", lambda f: f["role"] == "regular" and not f["ai"] and f["merged"]),
    ("  norm set, merged, with a qubes-issues reference", lambda f: norm(f) and f["merged"] and bool(f["issues"])),
    ("Occasional contributors, merged (no AI disclosure)", lambda f: f["role"] == "occasional" and not f["ai"] and f["merged"]),
    ("Occasional contributors, closed unmerged (no AI disclosure)", lambda f: f["role"] == "occasional" and not f["ai"] and f["state"] == "CLOSED"),
    ("Other contributors' AI-disclosed PRs, merged", lambda f: f["ai"] and f["role"] not in ("ours",) and f["merged"]),
    ("  of which hippalectryon-0", lambda f: f["author"] == "hippalectryon-0" and f["merged"]),
    ("  of which other accounts that disclosed AI use", lambda f: f["ai"] and not f["flagged"] and f["role"] not in ("ours", "ai_account") and f["merged"]),
    ("  of which accounts maintainers flagged for undisclosed AI use", lambda f: f["flagged"] and f["merged"]),
    ("Other contributors' AI-disclosed PRs, closed unmerged", lambda f: f["ai"] and f["role"] not in ("ours",) and f["state"] == "CLOSED"),
    ("Ours (faycalbaklouti), all", lambda f: f["role"] == "ours"),
    ("Ours, merged", lambda f: f["role"] == "ours" and f["merged"]),
]

group_stats = [(name, desc_stats([f for f in F if fn(f)])) for name, fn in GROUPS]

repos = sorted({f["repo"] for f in F})
repo_rows = []
overall_norm = [f for f in F if norm(f) and f["merged"]]
ov = desc_stats(overall_norm)
for r in repos:
    rows = [f for f in F if f["repo"] == r and norm(f) and f["merged"]]
    allr = [f for f in F if f["repo"] == r]
    s = desc_stats(rows)
    s["repo"] = r
    s["all_prs"] = len(allr)
    s["bots"] = sum(f["role"] == "bot" for f in allr)
    s["ai_prs"] = sum(f["ai"] for f in allr)
    s["ours"] = sum(f["role"] == "ours" for f in allr)
    s["done"] = all(p["_done"] for p in prs if p["repo"] == r)
    ext = [f for f in F if f["repo"] == r and f["role"] in ("regular", "occasional") and not f["ai"] and f["merged"]]
    s["external_merged"] = len(ext)
    s["external_vis_nonempty"] = q3([f["vis_words"] for f in ext if not f["empty"]])
    t75, t90 = balanced_quantiles(rows if s["n_nonempty"] >= 15 else overall_norm)
    s["budget_source"] = "repo" if s["n_nonempty"] >= 15 else "overall"
    s["top_author_share_pct"] = pct(max(collections.Counter(f["author"] for f in rows).values(), default=0), len(rows))
    s["budget_target"] = min(150, max(60, up10(t75 + OUR_EXTRA)))
    s["budget_limit"] = min(200, max(100, up10(t90 + OUR_EXTRA)))
    repo_rows.append(s)
repo_rows.sort(key=lambda s: (-s["n"], s["repo"]))


def commit_stats(rows):
    n = len(rows)
    nb = [r for r in rows if r["body_lines"] > 0]
    return {
        "n": n,
        "subject_len": q3([r["subject_len"] for r in rows]),
        "subject_over_72_pct": pct(sum(r["subject_len"] > 72 for r in rows), n),
        "prefix_pct": pct(sum(r["prefix"] for r in rows), n),
        "top_prefixes": collections.Counter(r["prefix_word"] for r in rows if r["prefix_word"]).most_common(12),
        "lowercase_start_pct": pct(sum(r["lower_start"] for r in rows), n),
        "past_tense_pct": pct(sum(r["past"] for r in rows), n),
        "gerund_pct": pct(sum(r["gerund"] for r in rows), n),
        "period_pct": pct(sum(r["period"] for r in rows), n),
        "no_body_pct": pct(n - len(nb), n),
        "body_words_nonempty": q3([r["body_words"] for r in nb]),
        "body_lines_nonempty": q3([r["body_lines"] for r in nb]),
        "body_line_over_76_pct": pct(sum(r["max_line"] > 76 for r in nb), len(nb)),
        "body_bullets_pct": pct(sum(r["bullets"] > 0 for r in nb), len(nb)),
        "issue_ref_line_pct": pct(sum(r["qi_ref_line"] for r in rows), n),
        "signed_off_pct": pct(sum(r["signed_off"] for r in rows), n),
        "trailers": collections.Counter(t for r in rows for t in set(r["trailers"])).most_common(12),
    }


merged_keys = {(f["repo"], f["number"]) for f in F if f["merged"]}
CGROUPS = [
    ("Maintainers (merged PRs)", lambda c: c["role"] == "maintainer" and not c["ai"] and (c["repo"], c["pr"]) in merged_keys),
    ("Regular contributors (merged PRs)", lambda c: c["role"] == "regular" and not c["ai"] and (c["repo"], c["pr"]) in merged_keys),
    ("Occasional contributors (merged PRs)", lambda c: c["role"] == "occasional" and not c["ai"] and (c["repo"], c["pr"]) in merged_keys),
    ("Other contributors' AI-disclosed PRs (merged)", lambda c: c["ai"] and c["role"] != "ours" and (c["repo"], c["pr"]) in merged_keys),
    ("Ours (all)", lambda c: c["role"] == "ours"),
]
commit_group_stats = [(name, commit_stats([c for c in C if fn(c)])) for name, fn in CGROUPS]

issue_forms_pr = collections.Counter(fm for f in overall_norm for fm in f["forms"])
issue_pos_pr = collections.Counter(f["pos"] for f in overall_norm if f["issues"])
cforms = collections.Counter()
for p in prs:
    if role.get(p["author"]) not in ("maintainer", "regular") or prsfeat.is_ai(p) or not p.get("merged"):
        continue
    for c in p.get("commits") or []:
        for l in (c.get("body") or "").replace("\r", "").split("\n"):
            if re.search(r"qubes-issues(#|/issues/)\d+", l, re.I):
                s = l.strip()
                if re.match(r"(?i)^qubesos/qubes-issues#\d+", s):
                    k = "QubesOS/qubes-issues#N (bare line)"
                elif re.match(r"(?i)^https://github\.com/qubesos/qubes-issues/issues/\d+", s):
                    k = "issue URL (bare line)"
                else:
                    m = re.match(r"^\W*([A-Za-z][A-Za-z -]{0,14}?)\s*(:)?\s*(https://|qubesos/|#)", s, re.I)
                    style = "URL" if "github.com" in s.lower() else "QubesOS/qubes-issues#N"
                    k = f"{m.group(1)}{':' if m.group(2) else ''} {style}" if m else "inside a sentence"
                cforms[k] += 1

ext_roles = ("regular", "occasional", "ghost")
MCx = [r for r in MC if r["pr_role"] in ext_roles and not r["pr_ai"]]
MCai = [r for r in MC if r["pr_ai"] or r["pr_role"] in ("ours", "ai_account")]
MCm = [r for r in MC if r["pr_role"] == "maintainer" and not r["pr_ai"]]
cnt_all, prs_all = prsreview.counts_by_group(MC)
cnt_x, prs_x = prsreview.counts_by_group(MCx)
cnt_ai, prs_ai = prsreview.counts_by_group(MCai)
cnt_m, prs_m = prsreview.counts_by_group(MCm)
labels = {k: label for k, label, _ in prsreview.REQUEST_GROUPS}
labels.update({"command_or_signed": "Bot commands, signed approvals, openQA summaries", "suggestion_only": "Bare ```suggestion block", "other": "Not matched (code-specific discussion)"})
LENGTH_RX = re.compile(r"(shorter|shorten|too long|too verbose|verbose|wall of text|concise|tl;?dr|hard to (read|follow)|difficult to (read|follow)|long description|lengthy)", re.I)
length_comments_human = [r for r in MC if r["pr_role"] in ("maintainer", "regular", "occasional", "ghost") and not r["pr_ai"]
                         and LENGTH_RX.search(prsreview.clean_for_match(r["body"]))]
reviewer_words = {
    "all": q3([r["words"] for r in MC if r["cats"] != ["command_or_signed"]]),
    "thread": q3([r["words"] for r in MC if r["kind"] == "thread" and r["cats"] != ["command_or_signed"]]),
    "comment": q3([r["words"] for r in MC if r["kind"] == "comment" and r["cats"] != ["command_or_signed"]]),
}
suggestion_pct = pct(sum(r["has_suggestion"] for r in MC), len(MC))


def reply_stats(rows):
    n = len(rows)
    lags = [r["lag_h"] for r in rows if r["lag_h"] is not None]
    return {
        "n": n,
        "words": q3([r["words"] for r in rows]),
        "words_thread": q3([r["words"] for r in rows if r["kind"] == "thread"]),
        "words_comment": q3([r["words"] for r in rows if r["kind"] == "comment"]),
        "forms": {k: pct(v, n) for k, v in collections.Counter(r["form"] for r in rows).most_common()},
        "mentions_change_pct": pct(sum(r["mentions_change"] for r in rows), n),
        "lag_h": q3(lags),
        "lag_within_24h_pct": pct(sum(1 for x in lags if x <= 24), len(lags)),
        "outcomes": {k: pct(v, n) for k, v in collections.Counter(r["outcome"] for r in rows).most_common()},
        "merged_pct": pct(sum(r["merged"] for r in rows), n),
    }


RGROUPS = [
    ("Maintainers replying on their own PRs", lambda x: x["role"] == "maintainer" and not x["ai"]),
    ("Regular contributors", lambda x: x["role"] == "regular" and not x["ai"]),
    ("Occasional contributors", lambda x: x["role"] == "occasional" and not x["ai"]),
    ("Other contributors' AI-disclosed PRs", lambda x: x["ai"] and x["role"] != "ours"),
    ("Ours", lambda x: x["role"] == "ours"),
]
reply_group_stats = [(name, reply_stats([x for x in AR if fn(x)])) for name, fn in RGROUPS]
good = [x for x in AR if not x["ai"] and x["role"] in ("regular", "occasional", "maintainer") and x["outcome"] in ("approved", "positive", "closed-thread", "merged-no-reply") and x["merged"]]
good_stats = reply_stats(good)

FIXUP_RX = re.compile(r"^(fixup!|squash!|address(ed)? (review|comments?)|apply suggestions? from code review|review (fixes|comments|changes)|fix(es)? (after|from|per) review|implement @\w+ comments|update .* per review|wip\b)", re.I)


def bucket(w):
    return "0" if w == 0 else "1-50" if w <= 50 else "51-100" if w <= 100 else "101-200" if w <= 200 else ">200"


length_outcomes = {}
for gname, gfn in [("external_human", lambda f: f["role"] in ("regular", "occasional") and not f["ai"]),
                   ("ai_others", lambda f: f["ai"] and f["role"] != "ours"),
                   ("ours", lambda f: f["role"] == "ours")]:
    rows = [f for f in F if gfn(f)]
    length_outcomes[gname] = {}
    for b in ["0", "1-50", "51-100", "101-200", ">200"]:
        r = [f for f in rows if bucket(f["vis_words"]) == b]
        closed = [f for f in r if f["state"] in ("MERGED", "CLOSED")]
        length_outcomes[gname][b] = {"n": len(r), "closed": len(closed), "merged_of_closed_pct": pct(sum(f["merged"] for f in closed), len(closed)) if closed else None,
                                     "open": sum(f["state"] == "OPEN" for f in r), "merge_days": q3([f["merge_days"] for f in r if f["merge_days"] is not None])}

GUI_REPOS = ["qubes-desktop-linux-manager", "qubes-desktop-linux-menu", "qubes-manager", "qubes-anaconda", "qubes-desktop-linux-xfce4", "qubes-desktop-linux-kde",
             "qubes-artwork", "qubes-desktop-linux-i3-settings-qubes", "qubes-desktop-linux-awesome", "qubes-gui-daemon", "qubes-desktop-linux-common", "qubes-desktop-linux-xfce4-xfwm4"]
gui_rows = [f for f in F if f["repo"] in GUI_REPOS and f["merged"] and not f["ai"] and f["role"] in ("maintainer", "regular", "occasional")]
gui_images = {"merged": len(gui_rows), "with_images": sum(f["n_images"] > 0 or f["n_videos"] > 0 for f in gui_rows),
              "external_merged": sum(f["role"] != "maintainer" for f in gui_rows), "external_with_images": sum((f["n_images"] > 0 or f["n_videos"] > 0) and f["role"] != "maintainer" for f in gui_rows)}

sec_rows = []
for s in SEC:
    p = s["p"]
    sec_rows.append({
        "url": p["url"], "repo": p["repo"], "author": p["author"], "role": s["role"], "state": p["state"],
        "title": p["title"], "terms": ";".join(s["strong"]), "not_security_statement": s["not_sec"],
        "body_words": s["body_words"], "body_states_security": s["body_states_sec"], "commit_states_security": s["commit_states_sec"],
    })
sec_norm = [r for r in sec_rows if r["role"] in ("maintainer", "regular")]

summary = {
    "repos_with_data": len(repos),
    "repos_done": sum(1 for s in repo_rows if s["done"]),
    "prs": len(F),
    "commits": len(C),
    "maintainer_comments": len(MC),
    "author_replies": len(AR),
    "roles": collections.Counter(role.values()),
    "ai_flagged_accounts": sorted(prsfeat.AI_FLAGGED),
    "maintainers": sorted(maint),
    "regulars": sorted(a for a, r in role.items() if r == "regular"),
    "group_stats": group_stats,
    "commit_group_stats": commit_group_stats,
    "issue_forms_pr": issue_forms_pr.most_common(20),
    "issue_pos_pr": issue_pos_pr,
    "issue_forms_commit": cforms.most_common(20),
    "review_counts": {k: {"label": labels.get(k, k), "all": cnt_all[k], "all_prs": len(prs_all[k]), "external": cnt_x[k], "external_prs": len(prs_x[k]), "ai": cnt_ai[k], "maintainer_prs": cnt_m[k]} for k in labels},
    "review_totals": {"all": len(MC), "external": len(MCx), "ai": len(MCai), "maintainer": len(MCm)},
    "length_comments_on_human_prs": [[r["pr_url"], r["by"], r["kind"], r.get("path")] for r in length_comments_human],
    "repos_in_inventory_without_prs": sorted(os.path.basename(f)[:-6] for f in __import__("glob").glob(os.path.join(DATA, "*.jsonl")) if os.path.getsize(f) == 0),
    "reviewer_words": reviewer_words,
    "suggestion_pct": suggestion_pct,
    "reply_group_stats": reply_group_stats,
    "good_reply_stats": good_stats,
    "fixup_commits": {g: [sum(1 for p in prs if p.get("merged") and not prsfeat.is_ai(p) and role.get(p["author"]) == g),
                           sum(1 for p in prs if p.get("merged") and not prsfeat.is_ai(p) and role.get(p["author"]) == g
                               and any(FIXUP_RX.search(c.get("subject") or "") for c in p.get("commits") or []))] for g in ("maintainer", "regular", "occasional")},
    "length_outcomes": length_outcomes,
    "gui_images": gui_images,
    "security": {"n": len(sec_rows), "norm": len(sec_norm),
                 "norm_body_states_pct": pct(sum(r["body_states_security"] for r in sec_norm), len(sec_norm)),
                 "norm_not_security_pct": pct(sum(r["not_security_statement"] for r in sec_norm), len(sec_norm)),
                 "norm_body_words": q3([r["body_words"] for r in sec_norm])},
    "overall_norm": ov,
}
json.dump(summary, open(os.path.join(OUT, "summary.json"), "w"), indent=1, default=str)
json.dump(repo_rows, open(os.path.join(OUT, "repo_stats.json"), "w"), indent=1, default=str)


def wcsv(name, rows, fields):
    with open(os.path.join(OUT, name), "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=fields, extrasaction="ignore")
        w.writeheader()
        for r in rows:
            w.writerow({k: (";".join(map(str, r[k])) if isinstance(r.get(k), (list, tuple, set)) else r.get(k)) for k in fields})


wcsv("pr_features.csv", F, ["repo", "number", "url", "author", "role", "ai", "flagged", "state", "merged", "created", "merged_at", "merge_days", "first_maint_h",
                           "empty", "vis_words", "all_words", "n_headings", "n_bold_heads", "n_bullets", "n_numbered", "n_checkboxes", "has_table",
                           "n_details", "n_code_blocks", "n_images", "n_videos", "n_links", "issues", "kw_fix", "forms", "pos", "test", "untested_note",
                           "body_is_commit_body", "title_len", "title_prefix", "title_tag", "commit_count", "maint_comments", "changes_requested", "approved", "ends_ai_line", "em_dashes"])
wcsv("commit_features.csv", C, ["repo", "pr", "url", "author", "role", "ai", "subject", "subject_len", "prefix", "prefix_word", "lower_start", "past", "gerund",
                               "period", "body_lines", "body_words", "max_line", "trailers", "qi_ref_line", "signed_off", "bullets"])
for r in MC:
    r["excerpt"] = re.sub(r"\s+", " ", prsreview.clean_for_match(r["body"]))[:240]
wcsv("maintainer_comments.csv", MC, ["repo", "number", "pr_url", "pr_author", "pr_role", "pr_ai", "merged", "by", "kind", "path", "at", "state", "words", "has_suggestion", "cats", "excerpt"])
for x in AR:
    x["pr_url"] = x["pr"]["url"]
    x["repo"] = x["pr"]["repo"]
    x["excerpt"] = re.sub(r"\s+", " ", prsreview.clean_for_match(x["body"]))[:240]
    x["prev_by"] = x["prev"].get("by")
    x["next_by"] = (x["next_maint"] or {}).get("by")
wcsv("author_replies.csv", AR, ["repo", "pr_url", "by", "role", "ai", "kind", "path", "at", "prev_by", "lag_h", "words", "form", "mentions_change", "outcome", "next_by", "merged", "excerpt"])
wcsv("security_prs.csv", sec_rows, list(sec_rows[0].keys()) if sec_rows else ["url"])
wcsv("repo_stats.csv", [dict(s, vis_med=s["vis"][0], vis_p75=s["vis"][1], vis_p90=s["vis"][2], ne_med=s["vis_nonempty"][0], ne_p75=s["vis_nonempty"][1], ne_p90=s["vis_nonempty"][2]) for s in repo_rows],
     ["repo", "done", "all_prs", "bots", "ai_prs", "ours", "n", "n_nonempty", "empty_pct", "vis_med", "vis_p75", "vis_p90", "ne_med", "ne_p75", "ne_p90", "headings_pct", "lists_pct",
      "folds_pct", "code_pct", "images_pct", "issue_pct", "body_is_commit_pct", "test_any_pct", "external_merged", "top_author_share_pct", "budget_source", "budget_target", "budget_limit"])

with open(os.path.join(OUT, "repo_table.md"), "w") as fh:
    fh.write("| Repository | PRs collected | Norm merged | Top author % | Empty % | Visible words med/p75/p90 | Non-empty med/p75/p90 | Lists % | Code % | Images % | Issue ref % | Body = commit % | Mentions testing % | Budget target/limit |\n")
    fh.write("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n")
    for s in repo_rows:
        v, ne = s["vis"], s["vis_nonempty"]
        fh.write(f"| {s['repo']} | {s['all_prs']} | {s['n']} | {s['top_author_share_pct']} | {s['empty_pct']} | {v[0]}/{v[1]}/{v[2]} | {ne[0]}/{ne[1]}/{ne[2]} | {s['lists_pct']} | {s['code_pct']} | {s['images_pct']} | {s['issue_pct']} | {s['body_is_commit_pct']} | {s['test_any_pct']} | {s['budget_target']}/{s['budget_limit']}{'' if s['budget_source'] == 'repo' else '*'} |\n")

print(json.dumps({"repos": len(repos), "done": summary["repos_done"], "prs": len(F), "commits": len(C), "maint_comments": len(MC), "replies": len(AR), "sec": len(sec_rows)}))
