#!/usr/bin/env python3
"""Low-overhead GitHub GraphQL watcher for all Qubes OS PRs, issues, and security-lab activity.

Polls every 45s using a single batched GraphQL query (checking rateLimit cost).
Exits 0 and prints a concise event report the moment any maintainer comment,
review, inline thread, maintainer push, PR merge/close/draft change, merge
conflict, label/milestone change, issue update, security-lab repo comment/issue/PR,
newly discovered QubesOS thread involving @faycalbaklouti, or CI/Codecov/signing
failure occurs so the OpenCode session wakes up immediately via
<background-result kind="shell">.
"""

import http.client
import json
import os
import ssl
import sys
import time
import urllib.error
import urllib.request

STATE_PATH = "/home/user/sec/state.json"
TOKEN_PATH = "/home/user/ghub"
POLL_SECONDS = 60

OUR_PRS = [
    ("qubes-app-linux-split-gpg2", 43),
    ("qubes-builder-archlinux", 83),
    ("qubes-gui-daemon", 190),
    ("qubes-gui-daemon", 191),
    ("qubes-gui-daemon", 193),
    ("qubes-gui-daemon", 195),
    ("qubes-gui-daemon", 196),
    ("qubes-gui-daemon", 197),
    ("qubes-gui-daemon", 198),
    ("qubes-gui-agent-windows", 15),
    ("qubes-gui-agent-windows", 16),
    ("qubes-manager", 484),
    ("qubes-notification-proxy", 24),
    ("qubes-core-qrexec", 256),
    ("qubes-core-qrexec", 257),
    ("qubes-core-qrexec", 258),
    ("qubes-core-qrexec", 259),
    ("qubes-core-qrexec", 260),
    ("qubes-core-agent-linux", 703),
    ("qubes-core-agent-linux", 704),
    ("qubes-core-agent-linux", 705),
    ("qubes-core-agent-linux", 706),
    ("qubes-core-agent-linux", 707),
    ("qubes-core-agent-linux", 709),
    ("qubes-core-agent-windows", 19),
    ("qubes-core-agent-windows", 20),
    ("qubes-core-agent-windows", 21),
    ("qubes-core-admin", 997),
    ("qubes-core-admin", 999),
    ("qubes-core-admin", 1000),
    ("qubes-core-admin", 1005),
    ("qubes-core-admin", 1006),
    ("qubes-core-admin", 1007),
    ("qubes-core-admin", 1008),
    ("qubes-core-admin", 1009),
    ("qubes-core-admin", 1010),
    ("qubes-core-admin", 1011),
    ("qubes-core-admin-client", 540),
    ("qubes-core-admin-client", 541),
    ("qubes-core-admin-client", 542),
    ("qubes-core-admin-client", 543),
    ("qubes-core-admin-linux", 250),
    ("qubes-core-admin-linux", 251),
    ("qubes-core-admin-addon-whonix", 32),
    ("qubes-desktop-linux-common", 83),
    ("qubes-desktop-linux-common", 84),
    ("qubes-desktop-linux-manager", 362),
    ("qubes-desktop-linux-manager", 363),
    ("qubes-desktop-linux-manager", 364),
    ("qubes-desktop-linux-manager", 365),
    ("qubes-fwupd", 12),
    ("qubes-gui-agent-linux", 280),
    ("qubes-linux-utils", 155),
    ("qubes-linux-utils", 156),
    ("qubes-linux-kernel", 1426),
    ("qubes-linux-kernel", 1427),
    ("qubes-vmm-xen", 224),
    ("qubes-vmm-xen", 226),
    ("qubes-vmm-xen", 227),
    ("qubes-windows-utils", 11),
    # Recently merged PRs watched for post-merge maintainer comments
    ("qubes-core-qubesdb", 86),
    ("qubes-linux-kernel", 1422),
]

MAINT_PRS = [
    ("qubes-gui-agent-linux", 278),
    ("qubes-gui-agent-linux", 279),
    ("qubes-desktop-linux-manager", 361),
    # Unblocks qubes-vmm-xen#224 Arch CI (iasl -> acpica) once merged
    ("qubes-vmm-xen", 225),
    # Merged/closed maintainer PRs tied to our audit watched for follow-ups
    ("qubes-gui-daemon", 188),
    ("qubes-gui-daemon", 189),
    ("qubes-core-agent-linux", 702),
]

EXT_PRS = [
    ("fwupd", "fwupd", 11575),
]

ISSUES = [
    # Open qubes-issues
    11121,
    11315,
    11318,
    11319,
    11320,
    11321,
    11325,
    11328,
    11330,
    11331,
    11348,
    11350,
    11351,
    11352,
    11354,
    11355,
    11356,
    11357,
    11358,
    11359,
    11360,
    11361,
    11362,
    11363,
    11364,
    11365,
    11366,
    11367,
    11368,
    11369,
    # Closed qubes-issues watched for follow-up maintainer replies or reopenings
    11310,
    11316,
    11317,
    11322,
    11323,
    11324,
    11326,
    11327,
    11329,
]

IGNORED_COMMENT_AUTHORS = {"faycalbaklouti", "codecov", "codecov[bot]", "codecov-commenter"}


def all_pr_specs():
    return (
        [("our", "QubesOS", repo, num) for repo, num in OUR_PRS]
        + [("maint", "QubesOS", repo, num) for repo, num in MAINT_PRS]
        + [("our", owner, repo, num) for owner, repo, num in EXT_PRS]
    )


def build_query():
    parts = [
        "query {",
        "  rateLimit { cost remaining resetAt }",
    ]
    for idx, (kind, owner, repo, num) in enumerate(all_pr_specs()):
        alias = f"{kind}_{idx}"
        parts.append(
            f"""
  {alias}: repository(owner: "{owner}", name: "{repo}") {{
    pullRequest(number: {num}) {{
      number
      title
      state
      merged
      mergeable
      isDraft
      headRefOid
      milestone {{ title }}
      labels(first: 20) {{ nodes {{ name }} }}
      comments(last: 10) {{
        totalCount
        nodes {{ id databaseId updatedAt author {{ login }} body }}
      }}
      reviews(last: 15) {{
        totalCount
        nodes {{
          id databaseId state submittedAt author {{ login }} body
          comments(last: 30) {{
            nodes {{ id databaseId updatedAt path line author {{ login }} body }}
          }}
        }}
      }}
      commits(last: 1) {{
        nodes {{
          commit {{
            oid
            committer {{ user {{ login }} }}
            statusCheckRollup {{
              state
              contexts(first: 25) {{
                nodes {{
                  __typename
                  ... on StatusContext {{ context state description }}
                  ... on CheckRun {{ name status conclusion }}
                }}
              }}
            }}
          }}
        }}
      }}
    }}
  }}"""
        )

    parts.append('  issues_repo: repository(owner: "QubesOS", name: "qubes-issues") {')
    for num in ISSUES:
        parts.append(
            f"""
    iss_{num}: issue(number: {num}) {{
      number
      title
      state
      milestone {{ title }}
      labels(first: 20) {{ nodes {{ name }} }}
      comments(last: 10) {{
        totalCount
        nodes {{ id databaseId updatedAt author {{ login }} body }}
      }}
    }}"""
        )
    parts.append("  }")

    parts.append(
        """
  seclab: repository(owner: "faycalbaklouti", name: "qubes-os-security-lab") {
    commitComments(last: 10) {
      totalCount
      nodes { databaseId updatedAt author { login } commit { oid } body }
    }
    issues(last: 15) {
      totalCount
      nodes {
        number title state updatedAt author { login }
        comments(last: 10) {
          totalCount
          nodes { databaseId updatedAt author { login } body }
        }
      }
    }
    pullRequests(last: 15) {
      totalCount
      nodes {
        number title state merged updatedAt author { login }
        comments(last: 10) {
          totalCount
          nodes { databaseId updatedAt author { login } body }
        }
        reviews(last: 10) {
          totalCount
          nodes { databaseId state submittedAt author { login } body }
        }
      }
    }
  }
  dynamic_qubes: search(query: "org:QubesOS involves:faycalbaklouti", type: ISSUE, first: 50) {
    nodes {
      __typename
      ... on PullRequest {
        repository { nameWithOwner }
        number title state merged updatedAt
        comments { totalCount }
        reviews { totalCount }
      }
      ... on Issue {
        repository { nameWithOwner }
        number title state updatedAt
        comments { totalCount }
      }
    }
  }
}"""
    )
    return "\n".join(parts)


QUERY = build_query()

EXPLICIT_KEYS = (
    {f"{owner}/{repo}#{num}" for _, owner, repo, num in all_pr_specs()}
    | {f"QubesOS/qubes-issues#{num}" for num in ISSUES}
)


def fetch_snapshot(token):
    body = json.dumps({"query": QUERY}).encode("utf-8")
    req = urllib.request.Request(
        "https://api.github.com/graphql",
        data=body,
        method="POST",
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
            "User-Agent": "qubes-os-security-lab-watcher",
        },
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        payload = json.loads(resp.read().decode("utf-8"))
    if "errors" in payload:
        raise RuntimeError(f"GraphQL errors: {payload['errors']}")
    data = payload["data"]

    snap = {
        "rateLimit": data.get("rateLimit"),
        "prs": {},
        "issues": {},
        "seclab": {"commitComments": [], "issues": {}, "prs": {}},
        "dynamic": {},
    }

    for idx, (kind, owner, repo, num) in enumerate(all_pr_specs()):
        pr = data[f"{kind}_{idx}"]["pullRequest"]
        key = f"{owner}/{repo}#{num}"
        ext_comments = []
        for c in pr["comments"]["nodes"]:
            login = (c["author"] or {}).get("login", "")
            if login not in IGNORED_COMMENT_AUTHORS:
                ext_comments.append(
                    {
                        "id": c["databaseId"],
                        "author": login,
                        "updatedAt": c["updatedAt"],
                        "body": (c["body"] or "")[:500],
                    }
                )
        ext_reviews = []
        ext_inlines = []
        for r in pr["reviews"]["nodes"]:
            rlogin = (r["author"] or {}).get("login", "")
            if rlogin not in IGNORED_COMMENT_AUTHORS and (
                r["state"] != "COMMENTED" or (r["body"] or "").strip()
            ):
                ext_reviews.append(
                    {
                        "id": r["databaseId"],
                        "author": rlogin,
                        "state": r["state"],
                        "submittedAt": r["submittedAt"],
                        "body": (r["body"] or "")[:500],
                    }
                )
            for rc in r["comments"]["nodes"]:
                clogin = (rc["author"] or {}).get("login", "")
                if clogin not in IGNORED_COMMENT_AUTHORS:
                    ext_inlines.append(
                        {
                            "id": rc["databaseId"],
                            "author": clogin,
                            "updatedAt": rc["updatedAt"],
                            "path": rc["path"],
                            "line": rc["line"],
                            "body": (rc["body"] or "")[:500],
                        }
                    )
        ci_state = None
        tag_state = None
        sign_state = None
        committer_login = ""
        codecov_states = {}
        failed_checks = []
        commit_nodes = pr["commits"]["nodes"]
        if commit_nodes:
            c0 = commit_nodes[0]["commit"]
            committer_login = ((c0.get("committer") or {}).get("user") or {}).get("login") or ""
            rollup = c0.get("statusCheckRollup")
            if rollup:
                for ctx in rollup["contexts"]["nodes"]:
                    if ctx["__typename"] == "StatusContext":
                        cname = ctx["context"]
                        val = f"{ctx['state']}:{ctx['description']}"
                        if "continuous-integration" in cname:
                            ci_state = val
                        elif "maintainer-tag" in cname:
                            tag_state = val
                        elif "code-signing" in cname:
                            sign_state = val
                        elif "codecov" in cname:
                            codecov_states[cname] = val
                    elif ctx["__typename"] == "CheckRun":
                        concl = ctx.get("conclusion")
                        if concl in ("FAILURE", "TIMED_OUT", "ACTION_REQUIRED", "STARTUP_FAILURE"):
                            failed_checks.append(f"{ctx['name']}:{concl}")
        snap["prs"][key] = {
            "kind": kind,
            "title": pr["title"],
            "state": pr["state"],
            "merged": pr["merged"],
            "mergeable": pr["mergeable"],
            "isDraft": pr["isDraft"],
            "milestone": (pr.get("milestone") or {}).get("title"),
            "labels": sorted(n["name"] for n in pr["labels"]["nodes"]),
            "head": pr["headRefOid"],
            "committer": committer_login,
            "ci": ci_state,
            "tag": tag_state,
            "signing": sign_state,
            "codecov": codecov_states,
            "failedChecks": sorted(failed_checks),
            "commentCount": pr["comments"]["totalCount"],
            "reviewCount": pr["reviews"]["totalCount"],
            "comments": ext_comments,
            "reviews": ext_reviews,
            "inlines": ext_inlines,
        }

    iss_repo = data["issues_repo"]
    for num in ISSUES:
        iss = iss_repo[f"iss_{num}"]
        key = f"QubesOS/qubes-issues#{num}"
        ext_comments = []
        for c in iss["comments"]["nodes"]:
            login = (c["author"] or {}).get("login", "")
            if login not in IGNORED_COMMENT_AUTHORS:
                ext_comments.append(
                    {
                        "id": c["databaseId"],
                        "author": login,
                        "updatedAt": c["updatedAt"],
                        "body": (c["body"] or "")[:500],
                    }
                )
        snap["issues"][key] = {
            "title": iss["title"],
            "state": iss["state"],
            "milestone": (iss.get("milestone") or {}).get("title"),
            "labels": sorted(n["name"] for n in iss["labels"]["nodes"]),
            "commentCount": iss["comments"]["totalCount"],
            "comments": ext_comments,
        }

    seclab = data.get("seclab") or {}
    for cc in (seclab.get("commitComments") or {}).get("nodes", []):
        login = (cc.get("author") or {}).get("login", "")
        if login not in IGNORED_COMMENT_AUTHORS:
            snap["seclab"]["commitComments"].append(
                {
                    "id": cc["databaseId"],
                    "author": login,
                    "commit": (cc.get("commit") or {}).get("oid", "")[:10],
                    "updatedAt": cc["updatedAt"],
                    "body": (cc.get("body") or "")[:500],
                }
            )
    for siss in (seclab.get("issues") or {}).get("nodes", []):
        skey = f"faycalbaklouti/qubes-os-security-lab#{siss['number']}"
        scomments = [
            {
                "id": c["databaseId"],
                "author": (c.get("author") or {}).get("login", ""),
                "updatedAt": c["updatedAt"],
                "body": (c.get("body") or "")[:500],
            }
            for c in siss["comments"]["nodes"]
            if (c.get("author") or {}).get("login", "") not in IGNORED_COMMENT_AUTHORS
        ]
        snap["seclab"]["issues"][skey] = {
            "title": siss["title"],
            "state": siss["state"],
            "author": (siss.get("author") or {}).get("login", ""),
            "updatedAt": siss["updatedAt"],
            "comments": scomments,
        }
    for spr in (seclab.get("pullRequests") or {}).get("nodes", []):
        skey = f"faycalbaklouti/qubes-os-security-lab#{spr['number']}"
        scomments = [
            {
                "id": c["databaseId"],
                "author": (c.get("author") or {}).get("login", ""),
                "updatedAt": c["updatedAt"],
                "body": (c.get("body") or "")[:500],
            }
            for c in spr["comments"]["nodes"]
            if (c.get("author") or {}).get("login", "") not in IGNORED_COMMENT_AUTHORS
        ]
        sreviews = [
            {
                "id": r["databaseId"],
                "author": (r.get("author") or {}).get("login", ""),
                "state": r["state"],
                "submittedAt": r["submittedAt"],
                "body": (r.get("body") or "")[:500],
            }
            for r in spr["reviews"]["nodes"]
            if (r.get("author") or {}).get("login", "") not in IGNORED_COMMENT_AUTHORS
        ]
        snap["seclab"]["prs"][skey] = {
            "title": spr["title"],
            "state": spr["state"],
            "merged": spr["merged"],
            "author": (spr.get("author") or {}).get("login", ""),
            "updatedAt": spr["updatedAt"],
            "comments": scomments,
            "reviews": sreviews,
        }

    for node in (data.get("dynamic_qubes") or {}).get("nodes", []):
        if not node or "repository" not in node:
            continue
        key = f"{node['repository']['nameWithOwner']}#{node['number']}"
        if key in EXPLICIT_KEYS:
            continue
        snap["dynamic"][key] = {
            "type": node["__typename"],
            "title": node["title"],
            "state": node["state"],
            "merged": node.get("merged"),
            "updatedAt": node["updatedAt"],
            "commentCount": node["comments"]["totalCount"],
            "reviewCount": (node.get("reviews") or {}).get("totalCount", 0),
        }

    return snap


def diff_snapshots(old, cur):
    events = []
    for key, p in cur["prs"].items():
        o = old.get("prs", {}).get(key)
        if not o:
            if p["ci"] and p["ci"].startswith(("FAILURE", "ERROR")):
                events.append(f"CI FAILURE on newly promoted {key}: {p['ci']}")
            if p["signing"] and p["signing"].startswith(("FAILURE", "ERROR")):
                events.append(f"CODE SIGNING FAILURE on newly promoted {key}: {p['signing']}")
            if p.get("failedChecks"):
                events.append(f"CHECK RUN FAILURE on newly promoted {key}: {p['failedChecks']}")
            continue
        if p["state"] != o["state"] or p["merged"] != o["merged"]:
            events.append(
                f"PR STATE CHANGE {key}: {o['state']}(merged={o['merged']}) -> {p['state']}(merged={p['merged']})"
            )
        if p.get("isDraft") != o.get("isDraft"):
            events.append(
                f"PR DRAFT STATE CHANGE {key}: isDraft {o.get('isDraft')} -> {p.get('isDraft')}"
            )
        if (
            p["kind"] == "our"
            and p["state"] == "OPEN"
            and p.get("mergeable") == "CONFLICTING"
            and o.get("mergeable") != "CONFLICTING"
        ):
            events.append(f"MERGE CONFLICT DETECTED on {key} ({p['head'][:10]})")
        if p.get("labels", []) != o.get("labels", []):
            added = sorted(set(p.get("labels", [])) - set(o.get("labels", [])))
            removed = sorted(set(o.get("labels", [])) - set(p.get("labels", [])))
            events.append(
                f"PR LABELS CHANGED on {key}: +{added} -{removed} (now {p.get('labels', [])})"
            )
        if p.get("milestone") != o.get("milestone"):
            events.append(
                f"PR MILESTONE CHANGED on {key}: {o.get('milestone')} -> {p.get('milestone')}"
            )
        if p["head"] != o["head"]:
            if p["kind"] == "maint":
                events.append(
                    f"MAINTAINER PR NEW COMMIT {key}: {o['head'][:10]} -> {p['head'][:10]}"
                )
            elif p.get("committer") not in ("", "faycalbaklouti"):
                events.append(
                    f"MAINTAINER PUSH ON OUR PR {key} by @{p.get('committer')}: {o['head'][:10]} -> {p['head'][:10]}"
                )
        if p["tag"] != o["tag"]:
            events.append(f"MAINTAINER TAG UPDATE {key}: {o['tag']} -> {p['tag']}")
        if p["signing"] != o["signing"] and p["signing"] and p["signing"].startswith(("FAILURE", "ERROR")):
            events.append(f"CODE SIGNING FAILURE {key}: {o['signing']} -> {p['signing']}")
        if p["ci"] != o["ci"] and p["ci"] and p["ci"].startswith(("FAILURE", "ERROR")):
            events.append(f"CI FAILURE {key} ({p['head'][:10]}): {p['ci']}")
        for cname, cval in p.get("codecov", {}).items():
            oval = (o.get("codecov") or {}).get(cname)
            if cval != oval and cval.startswith(("FAILURE", "ERROR")):
                events.append(f"CODECOV FAILURE {key} ({cname}): {cval}")
        new_failed_checks = sorted(set(p.get("failedChecks", [])) - set(o.get("failedChecks", [])))
        if new_failed_checks:
            events.append(f"CHECK RUN FAILURE {key}: {new_failed_checks}")

        old_c = {c["id"]: c["updatedAt"] for c in o["comments"]}
        for c in p["comments"]:
            prev = old_c.get(c["id"], "")
            if c["updatedAt"] > prev:
                events.append(
                    f"NEW/UPDATED PR COMMENT on {key} by @{c['author']}: {c['body']!r}"
                )
            elif prev > c["updatedAt"]:
                c["updatedAt"] = prev

        old_r = {(r["id"], r["state"], r["submittedAt"]) for r in o["reviews"]}
        for r in p["reviews"]:
            if (r["id"], r["state"], r["submittedAt"]) not in old_r:
                events.append(
                    f"NEW PR REVIEW on {key} by @{r['author']} [{r['state']}]: {r['body']!r}"
                )

        old_i = {i["id"]: i["updatedAt"] for i in o["inlines"]}
        for i in p["inlines"]:
            prev = old_i.get(i["id"], "")
            if i["updatedAt"] > prev:
                events.append(
                    f"NEW/UPDATED INLINE COMMENT on {key} ({i['path']}:{i['line']}) by @{i['author']}: {i['body']!r}"
                )
            elif prev > i["updatedAt"]:
                i["updatedAt"] = prev

    for key, iss in cur["issues"].items():
        o = old.get("issues", {}).get(key)
        if not o:
            continue
        if iss["state"] != o["state"]:
            events.append(f"ISSUE STATE CHANGE {key}: {o['state']} -> {iss['state']}")
        if iss.get("labels", []) != o.get("labels", []):
            added = sorted(set(iss.get("labels", [])) - set(o.get("labels", [])))
            removed = sorted(set(o.get("labels", [])) - set(iss.get("labels", [])))
            is_repo_bot_only = (
                iss["state"] == "CLOSED"
                and not removed
                and added
                and all(lbl.endswith(("-cur-test", "-cur-testing", "-cur-stable")) for lbl in added)
            )
            if not is_repo_bot_only:
                events.append(
                    f"ISSUE LABELS CHANGED on {key}: +{added} -{removed} (now {iss.get('labels', [])})"
                )
        if iss.get("milestone") != o.get("milestone"):
            events.append(
                f"ISSUE MILESTONE CHANGED on {key}: {o.get('milestone')} -> {iss.get('milestone')}"
            )
        old_c = {c["id"]: c["updatedAt"] for c in o["comments"]}
        for c in iss["comments"]:
            prev = old_c.get(c["id"], "")
            if c["updatedAt"] > prev:
                if not (iss["state"] == "CLOSED" and c["author"] == "qubesos-bot"):
                    events.append(
                        f"NEW/UPDATED ISSUE COMMENT on {key} by @{c['author']}: {c['body']!r}"
                    )
            elif prev > c["updatedAt"]:
                c["updatedAt"] = prev

    # Security lab repository activity
    old_sec = old.get("seclab") or {"commitComments": [], "issues": {}, "prs": {}}
    old_cc = {c["id"]: c["updatedAt"] for c in old_sec.get("commitComments", [])}
    for c in cur["seclab"]["commitComments"]:
        if old_cc.get(c["id"]) != c["updatedAt"]:
            events.append(
                f"NEW COMMIT COMMENT on qubes-os-security-lab@{c['commit']} by @{c['author']}: {c['body']!r}"
            )
    for skey, siss in cur["seclab"]["issues"].items():
        osiss = old_sec.get("issues", {}).get(skey)
        if not osiss:
            if siss["author"] not in IGNORED_COMMENT_AUTHORS:
                events.append(f"NEW SECURITY-LAB ISSUE {skey} by @{siss['author']}: {siss['title']!r}")
            continue
        if siss["state"] != osiss["state"]:
            events.append(f"SECURITY-LAB ISSUE STATE {skey}: {osiss['state']} -> {siss['state']}")
        occ = {c["id"]: c["updatedAt"] for c in osiss.get("comments", [])}
        for c in siss["comments"]:
            if occ.get(c["id"]) != c["updatedAt"]:
                events.append(f"NEW SECURITY-LAB ISSUE COMMENT {skey} by @{c['author']}: {c['body']!r}")
    for skey, spr in cur["seclab"]["prs"].items():
        ospr = old_sec.get("prs", {}).get(skey)
        if not ospr:
            if spr["author"] not in IGNORED_COMMENT_AUTHORS:
                events.append(f"NEW SECURITY-LAB PR {skey} by @{spr['author']}: {spr['title']!r}")
            continue
        if spr["state"] != ospr["state"] or spr["merged"] != ospr["merged"]:
            events.append(f"SECURITY-LAB PR STATE {skey}: {ospr['state']} -> {spr['state']}")
        occ = {c["id"]: c["updatedAt"] for c in ospr.get("comments", [])}
        for c in spr["comments"]:
            if occ.get(c["id"]) != c["updatedAt"]:
                events.append(f"NEW SECURITY-LAB PR COMMENT {skey} by @{c['author']}: {c['body']!r}")
        orr = {(r["id"], r["state"], r["submittedAt"]) for r in ospr.get("reviews", [])}
        for r in spr["reviews"]:
            if (r["id"], r["state"], r["submittedAt"]) not in orr:
                events.append(f"NEW SECURITY-LAB PR REVIEW {skey} by @{r['author']} [{r['state']}]: {r['body']!r}")

    # Dynamically discovered QubesOS PRs/issues involving @faycalbaklouti
    old_dyn = old.get("dynamic") or {}
    for dkey, dval in cur.get("dynamic", {}).items():
        od = old_dyn.get(dkey)
        if not od:
            events.append(
                f"NEW DYNAMIC QUBESOS THREAD {dkey} [{dval['type']} {dval['state']}]: {dval['title']!r}"
            )
            continue
        if (
            dval["state"] != od["state"]
            or dval.get("merged") != od.get("merged")
            or dval["commentCount"] != od["commentCount"]
            or dval["reviewCount"] != od["reviewCount"]
        ):
            events.append(
                f"DYNAMIC QUBESOS UPDATE {dkey}: state={od['state']}->{dval['state']} "
                f"comments={od['commentCount']}->{dval['commentCount']} "
                f"reviews={od['reviewCount']}->{dval['reviewCount']}"
            )

    return events


def save_state(snap):
    os.makedirs(os.path.dirname(STATE_PATH), exist_ok=True)
    tmp = STATE_PATH + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(snap, fh, indent=2)
    os.replace(tmp, STATE_PATH)


TRANSIENT_ERRORS = (
    urllib.error.URLError,
    http.client.HTTPException,
    ssl.SSLError,
    json.JSONDecodeError,
    TimeoutError,
    RuntimeError,
    OSError,
)


def main():
    token = open(TOKEN_PATH, encoding="utf-8").read().strip()
    once = "--init" in sys.argv
    while True:
        try:
            snap = fetch_snapshot(token)
            break
        except TRANSIENT_ERRORS:
            if once:
                raise
            time.sleep(10)
    rl = snap.get("rateLimit") or {}
    if once or not os.path.exists(STATE_PATH):
        save_state(snap)
        print(
            f"Initialized baseline state ({len(snap['prs'])} PRs, {len(snap['issues'])} issues, "
            f"{len(snap['dynamic'])} dynamic threads; query cost={rl.get('cost')}, "
            f"remaining={rl.get('remaining')})."
        )
        if once:
            for k, v in snap["prs"].items():
                if v["state"] == "OPEN" and v["ci"] and not v["ci"].startswith("SUCCESS"):
                    print(f"  Non-green CI on open PR: {k} -> {v['ci']}")
            return

    baseline = json.load(open(STATE_PATH, encoding="utf-8"))
    # Check immediately against saved baseline before sleeping so zero gap exists!
    events = diff_snapshots(baseline, snap)
    if events:
        save_state(snap)
        print("QUBES_WATCHER_TRIGGERED")
        for ev in events:
            print(" -", ev)
        return

    # Update silent fields (e.g. PENDING -> SUCCESS CI transitions)
    save_state(snap)
    baseline = snap

    while True:
        time.sleep(POLL_SECONDS)
        try:
            cur = fetch_snapshot(token)
        except TRANSIENT_ERRORS:
            continue
        events = diff_snapshots(baseline, cur)
        save_state(cur)
        if events:
            print("QUBES_WATCHER_TRIGGERED")
            for ev in events:
                print(" -", ev)
            return
        baseline = cur


if __name__ == "__main__":
    main()
