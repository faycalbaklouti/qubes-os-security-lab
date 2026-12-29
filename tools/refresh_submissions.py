#!/usr/bin/env python3
"""Rewrite docs/submissions.md: every issue and pull request this audit opened on GitHub.

The list comes from the GitHub search API: items opened by the audit's account since the audit
began, minus the account's own repositories and the repositories of a separate graphics project.
The page is rewritten only when something in it changed, so a recurring job can run this and
commit whatever `git status` shows.

Token: GITHUB_TOKEN, else the contents of /home/user/ghub. It is sent only to api.github.com and
never printed. Standard library only.

Usage: python3 tools/refresh_submissions.py
"""

import datetime
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ACCOUNT = "faycalbaklouti"
AUDIT_START = "2026-11-29"
# Owners of the repositories of the account's separate graphics project, not part of this audit.
OTHER_PROJECT_OWNERS = {"boykopovar", "dfmbrollins", "flightlessmango"}
TOKEN_FILE = Path("/home/user/ghub")
OUT = Path(__file__).resolve().parents[1] / "docs" / "submissions.md"
SEARCH_LIMIT = 1000
TAG = re.compile(r"\s*\[(bug|sec|perf|feat):(low|mid|high)\]\s*$")
STAMP = "List as of "
OUTCOMES = {"completed": "completed", "not_planned": "not planned", "duplicate": "duplicate"}


def token():
    tok = os.environ.get("GITHUB_TOKEN", "").strip()
    if not tok and TOKEN_FILE.is_file():
        tok = TOKEN_FILE.read_text().strip()
    if not tok:
        sys.exit(f"no GitHub token: set GITHUB_TOKEN or create {TOKEN_FILE}")
    return tok


def get_json(url, tok):
    req = urllib.request.Request(url, headers={
        "Authorization": f"Bearer {tok}",
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "qubes-os-security-lab/refresh_submissions",
    })
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                return json.load(resp)
        except urllib.error.HTTPError as err:
            # The search API allows 30 requests a minute; other tools share this token.
            limited = err.code in (403, 429) and (
                err.headers.get("Retry-After") or err.headers.get("X-RateLimit-Remaining") == "0")
            if not limited or attempt == 3:
                sys.exit(f"GitHub API error {err.code} for {urllib.parse.urlsplit(url).path}")
            reset = err.headers.get("X-RateLimit-Reset")
            wait = int(err.headers.get("Retry-After") or (int(reset) - time.time() if reset else 60))
            time.sleep(min(max(wait, 1), 90))
    raise AssertionError("unreachable")


def search(kind, tok):
    query = f"author:{ACCOUNT} is:{kind} created:>={AUDIT_START}"
    items, page = [], 1
    while True:
        url = "https://api.github.com/search/issues?" + urllib.parse.urlencode(
            {"q": query, "per_page": 100, "page": page})
        data = get_json(url, tok)
        if data["incomplete_results"]:
            sys.exit(f"GitHub returned incomplete results for '{query}'; run again later")
        if data["total_count"] > SEARCH_LIMIT:
            sys.exit(f"'{query}' has {data['total_count']} results, more than the search API returns")
        items += data["items"]
        if len(items) >= data["total_count"] or not data["items"]:
            break
        page += 1
    if len(items) != data["total_count"]:
        sys.exit(f"'{query}': got {len(items)} of {data['total_count']} results")
    return items


def row(item):
    repo = "/".join(item["repository_url"].split("/")[-2:])
    pull = item.get("pull_request")
    if item["state"] == "open":
        state = "open"
    elif pull and pull.get("merged_at"):
        state = "merged"
    else:
        state = "closed"
    match = TAG.search(item["title"])
    if pull:
        outcome = "not merged"
    else:
        outcome = OUTCOMES.get(item.get("state_reason"), "closed")
    return {
        "repo": repo,
        "number": item["number"],
        "url": item["html_url"],
        "kind": ("PR (draft)" if item.get("draft") else "PR") if pull else "issue",
        "title": TAG.sub("", item["title"]),
        "tag": f"{match.group(1)}:{match.group(2)}" if match else "",
        "labels": sorted(label["name"] for label in item["labels"]),
        "updated": item["updated_at"],
        "state": state,
        "outcome": outcome,
    }


def cell(text):
    text = " ".join(text.split())
    for old, new in (("\\", "\\\\"), ("|", "\\|"), ("<", "&lt;"), (">", "&gt;")):
        text = text.replace(old, new)
    return text


def table(rows, closed):
    head = "| Item | Kind | Title | Tag | Labels | Last activity (UTC) |"
    rule = "|---|---|---|---|---|---|"
    if closed:
        head += " Outcome |"
        rule += "---|"
    lines = [head, rule]
    for r in rows:
        line = (f"| [{r['repo']}#{r['number']}]({r['url']}) | {r['kind']} | {cell(r['title'])} | "
                f"{'`' + r['tag'] + '`' if r['tag'] else '-'} | {cell(', '.join(r['labels'])) or '-'} | "
                f"{r['updated'][:10]} {r['updated'][11:16]} |")
        if closed:
            line += f" {r['outcome']} |"
        lines.append(line)
    return lines


def render(rows):
    groups = {state: sorted((r for r in rows if r["state"] == state),
                            key=lambda r: (r["updated"], r["repo"], r["number"]), reverse=True)
              for state in ("open", "merged", "closed")}
    lines = [
        "# Issues and pull requests opened by this audit",
        "",
        f"Every issue and pull request that the audit's GitHub account `{ACCOUNT}` opened since the audit "
        f"began on 29 November 2026, in every repository except the account's own and those of a "
        "separate graphics project. The tag is the `[kind:priority]` suffix of the title "
        "([title-suffix.md](title-suffix.md)), or `-` where the title has none. "
        "Mails to mailing lists are listed in the "
        "[submission manifest](audit-completion-and-submission-manifest-2026-12-11.md). "
        "Recent audit and tracker-only updates: "
        "[Waves 15 and 16 review](audits/qubes-waves15-16-opus-w2-2026-12-29.md), "
        "[Wave 17](audits/qubes-wave17-tcb-2026-12-29.md), "
        "[Wave 18](audits/qubes-wave18-tcb-2026-12-29.md), "
        "[Wave 19](audits/qubes-wave19-compositional-2026-12-29.md), and "
        "[Wave 20](audits/qubes-wave20-full-tcb-sweep-2026-12-29.md).",
        "",
        "This page is generated by [`tools/refresh_submissions.py`](../tools/refresh_submissions.py) "
        "from the GitHub search API; edit the script, not this page.",
        "",
        "| State | Pull requests | Issues | Total |",
        "|---|---:|---:|---:|",
    ]
    for state, label in (("open", "Open"), ("merged", "Merged"), ("closed", "Closed")):
        prs = sum(r["kind"] != "issue" for r in groups[state])
        lines.append(f"| {label} | {prs} | {len(groups[state]) - prs} | {len(groups[state])} |")
    prs = sum(r["kind"] != "issue" for r in rows)
    lines.append(f"| Total | {prs} | {len(rows) - prs} | {len(rows)} |")
    for state, title in (("open", "Open"), ("merged", "Merged pull requests"), ("closed", "Closed")):
        lines += ["", f"## {title} ({len(groups[state])})", ""]
        lines += table(groups[state], closed=state == "closed") if groups[state] else ["None."]
    return "\n".join(lines) + "\n"


def main():
    tok = token()
    rows = [row(item) for kind in ("pr", "issue") for item in search(kind, tok)]
    rows = [r for r in rows if r["repo"].split("/")[0] not in OTHER_PROJECT_OWNERS | {ACCOUNT}]
    body = render(rows)
    old = OUT.read_text() if OUT.is_file() else ""
    if re.sub(rf"(?m)^{STAMP}.*\n\n", "", old, count=1) == body:
        print(f"{OUT.relative_to(OUT.parents[1])} unchanged ({len(rows)} items)")
        return
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M")
    head, rest = body.split("\n\n", 1)
    OUT.write_text(f"{head}\n\n{STAMP}{now} UTC.\n\n{rest}")
    print(f"wrote {OUT.relative_to(OUT.parents[1])} ({len(rows)} items)")


if __name__ == "__main__":
    main()
