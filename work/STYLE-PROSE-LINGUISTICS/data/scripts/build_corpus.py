import argparse
import collections
import glob
import json
import os
import re

BOT_RX = re.compile(r"(\[bot\]$|-bot$|^dependabot|^github-actions|^renovate|^qubesos-bot$|^codecov)", re.I)
OURS = {"faycalbaklouti"}
AI_ACCOUNTS = {"hippalectryon-0", "benma-agent"}
AI_FLAGGED = {"Sahilll10", "akshat-lakhera", "bhuvan-somisetty", "khantnandeesh"}
MAINTAINERS = {
    "DemiMarie", "ElliotKillick", "Guiiix", "HW42", "Zrubi", "adrelanos", "andrewdavidwong", "ben-grande",
    "fepitre", "maiska", "marmarek", "marmarta", "mfc", "ninavizz", "notmuchtohide", "omeg", "piotrbartman",
    "rapenne-s", "rootkovska", "unman", "valpackett", "woju",
}
AI_DISCLOSURE_RX = re.compile(
    r"(written with ai assistance|\bai[- ]assisted\b|assisted by (an? )?(ai|llm|claude|chatgpt|copilot|gemini|codex)\b"
    r"|generated (with|by|using) (an? )?(ai|llm|claude|chatgpt|copilot|gemini|codex)\b"
    r"|co-authored-by:\s*(claude|copilot|chatgpt|openai|gemini|cursor|codex|sisyphus)"
    r"|with (the )?help of (an? )?(ai|llm|claude|chatgpt)\b|\U0001F916)",
    re.I,
)
STAFF_EMAIL_RX = re.compile(r"@(invisiblethingslab\.com|qubes-os\.org)$", re.I)
NOREPLY_RX = re.compile(r"^(?:\d+\+)?([\w-]+)@users\.noreply\.github\.com$", re.I)


def load_prs(data_dir):
    prs = []
    for fn in sorted(glob.glob(os.path.join(data_dir, "prs", "*.jsonl"))):
        repo = os.path.basename(fn)[: -len(".jsonl")]
        with open(fn, encoding="utf-8") as f:
            for line in f:
                p = json.loads(line)
                p["_repo"] = repo
                prs.append(p)
    return prs


def load_issues(data_dir):
    with open(os.path.join(data_dir, "issues", "qubes-issues.jsonl"), encoding="utf-8") as f:
        return [json.loads(line) for line in f]


def read_gitlog(paths):
    out = []
    for path in paths:
        data = open(path, encoding="utf-8", errors="replace").read()
        for rec in data.split("\x1e"):
            rec = rec.strip("\n")
            if not rec.strip():
                continue
            f = rec.split("\x1f")
            if len(f) < 7:
                continue
            out.append({
                "repo": f[0].split("=", 1)[1], "sha": f[1], "name": f[2], "email": f[3].lower(),
                "date": f[4], "subject": f[5], "body": f[6],
            })
    return out


def regular_contributors(prs):
    counts = collections.Counter()
    for p in prs:
        if p.get("merged") and not pr_is_ai(p):
            counts[p["author"]] += 1
    return {a for a, c in counts.items() if c >= 2}


def pr_is_ai(p):
    if p["author"] in AI_ACCOUNTS or p["author"] in AI_FLAGGED:
        return True
    blob = (p.get("body") or "") + "\n" + "\n".join(
        (c.get("subject") or "") + "\n" + (c.get("body") or "") for c in p.get("commits") or [])
    return bool(AI_DISCLOSURE_RX.search(blob))


def make_role(regulars):
    def role(login, text="", ai_context=False):
        if not login or login == "ghost" or BOT_RX.search(login):
            return None
        if login in OURS:
            return "ours"
        if login in AI_ACCOUNTS or login in AI_FLAGGED:
            return "ai_other"
        if login in MAINTAINERS:
            return "ai_other" if AI_DISCLOSURE_RX.search(text or "") else "maintainer"
        if ai_context or AI_DISCLOSURE_RX.search(text or ""):
            return "ai_other"
        if login in regulars:
            return "regular"
        return "user"
    return role


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("data_dir")
    ap.add_argument("gitlogs", nargs="+")
    ap.add_argument("--doc", required=True)
    ap.add_argument("--doc-sha", default="main")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    prs = load_prs(args.data_dir)
    issues = load_issues(args.data_dir)
    regulars = regular_contributors(prs) - MAINTAINERS - OURS - AI_ACCOUNTS - AI_FLAGGED
    role = make_role(regulars)
    units = []
    stats = collections.Counter()

    def add(**u):
        if u["group"] is None:
            stats["skipped_bot_or_ghost"] += 1
            return
        units.append(u)
        stats[(u["group"], u["type"])] += 1

    pr_commit_owner = {}
    for p in prs:
        ai = pr_is_ai(p)
        for c in p.get("commits") or []:
            pr_commit_owner[(p["_repo"], c["oid"][:12])] = (p["author"], ai, p["url"])

    gitlog = read_gitlog(args.gitlogs)
    email_votes = collections.defaultdict(collections.Counter)
    for c in gitlog:
        hit = pr_commit_owner.get((c["repo"], c["sha"][:12]))
        if hit and c["email"] and c["email"] != "@":
            email_votes[c["email"]][hit[0]] += 1
    email_login = {}
    for email, votes in email_votes.items():
        login, n = votes.most_common(1)[0]
        if n / sum(votes.values()) >= 0.6:
            email_login[email] = login
    seen_commits = set()
    for c in gitlog:
        key = (c["repo"], c["sha"][:12])
        hit = pr_commit_owner.get(key)
        login, ai_ctx = None, False
        if hit:
            login, ai_ctx = hit[0], hit[1]
        elif c["email"] in email_login:
            login = email_login[c["email"]]
        else:
            m = NOREPLY_RX.match(c["email"])
            if m:
                login = m.group(1)
        group = role(login, c["body"], ai_ctx) if login else None
        if login is None:
            if BOT_RX.search(c["name"]) or "bot@" in c["email"]:
                group = None
            elif STAFF_EMAIL_RX.search(c["email"]):
                group, login = "maintainer", "staff:" + c["email"].split("@")[0]
            else:
                group, login = "unmapped", "email:" + c["email"]
        seen_commits.add(key)
        url = f"https://github.com/QubesOS/{c['repo']}/commit/{c['sha']}"
        common = dict(group=group, author=login, repo=c["repo"], url=url, created=c["date"], kind="commit", title="", source="gitlog")
        add(id=f"cs:{c['repo']}:{c['sha'][:12]}", type="commit_subject", raw=c["subject"], **common)
        add(id=f"cb:{c['repo']}:{c['sha'][:12]}", type="commit_body", raw=c["body"], **common)

    for p in prs:
        ai = pr_is_ai(p)
        author = p["author"]
        g_author = role(author, p.get("body") or "", ai)
        base = dict(repo=p["_repo"], title=p.get("title") or "")
        add(id=f"pr:{p['_repo']}:{p['number']}", group=g_author, author=author, type="pr_description", raw=p.get("body") or "",
            url=p["url"], created=p.get("created"), kind="markdown", source="pr", **base)
        for c in p.get("commits") or []:
            key = (p["_repo"], c["oid"][:12])
            if key in seen_commits:
                continue
            seen_commits.add(key)
            url = f"https://github.com/QubesOS/{p['_repo']}/commit/{c['oid']}"
            g = role(author, c.get("body") or "", ai)
            common = dict(group=g, author=author, repo=p["_repo"], url=url, created=p.get("created"), kind="commit", title="", source="pr_commit")
            add(id=f"cs:{p['_repo']}:{c['oid'][:12]}", type="commit_subject", raw=c.get("subject") or "", **common)
            add(id=f"cb:{p['_repo']}:{c['oid'][:12]}", type="commit_body", raw=c.get("body") or "", **common)
        n = 0
        items = [("review", r) for r in p.get("reviews") or []]
        items += [("thread", c) for th in p.get("threads") or [] for c in th.get("comments") or []]
        items += [("comment", c) for c in p.get("comments") or []]
        for kind, c in items:
            body = c.get("body") or ""
            if not body.strip():
                continue
            n += 1
            by = c.get("by")
            is_author = by == author
            g = role(by, body, ai and is_author)
            add(id=f"pc:{p['_repo']}:{p['number']}:{n}", group=g, author=by,
                type="pr_reply" if is_author else "review_comment", raw=body, url=p["url"], created=c.get("at"),
                kind="markdown", source=kind, **base)

    for i in issues:
        author = i["author"]
        add(id=f"is:{i['number']}", group=role(author, i.get("body") or ""), author=author, type="issue_body",
            raw=i.get("body") or "", url=i["url"], created=i.get("created"), kind="markdown", repo="qubes-issues",
            title=i.get("title") or "", source="issue")
        for n, c in enumerate(i.get("comments") or [], 1):
            body = c.get("body") or ""
            if not body.strip():
                continue
            add(id=f"ic:{i['number']}:{n}", group=role(c.get("by"), body), author=c.get("by"), type="issue_comment",
                raw=body, url=i["url"], created=c.get("at"), kind="markdown", repo="qubes-issues",
                title=i.get("title") or "", source="issue_comment")

    doc_root = os.path.abspath(args.doc)
    for path in sorted(glob.glob(os.path.join(doc_root, "**", "*.rst"), recursive=True)):
        rel = os.path.relpath(path, doc_root)
        if rel.startswith(("_", ".")) or "/_" in rel:
            continue
        add(id=f"doc:{rel}", group="docs", author="qubes-doc", type="documentation",
            raw=open(path, encoding="utf-8", errors="replace").read(),
            url=f"https://github.com/QubesOS/qubes-doc/blob/{args.doc_sha}/{rel}", created=None, kind="rst",
            repo="qubes-doc", title="", source="doc")

    with open(args.out, "w", encoding="utf-8") as f:
        for u in units:
            f.write(json.dumps(u, ensure_ascii=False) + "\n")
    table = collections.defaultdict(dict)
    for k, v in stats.items():
        if isinstance(k, tuple):
            table[k[1]][k[0]] = v
    print(json.dumps({"units": len(units), "skipped": stats["skipped_bot_or_ghost"], "regulars": len(regulars),
                      "by_type_group": table}, indent=1, sort_keys=True))


if __name__ == "__main__":
    main()
