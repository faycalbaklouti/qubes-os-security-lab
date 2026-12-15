#!/usr/bin/env python3
"""Measure copied code in pull requests with dupdetect.py (read-only GETs).

usage: measure_prs.py <token-file> <prs.json> <out.json>

prs.json is a list of {"repo": "owner/name", "number": N, "group": "..."}.
For each PR the script reads the PR, its file list with patches, and the
changed code files at the PR head (at most MAX_FILES files of at most
MAX_BYTES each), then writes one record per PR to out.json with the
dupdetect results for K=2, 3, 4 and 6, the single-statement count
(K=1, statements of 30+ characters) and the share of added non-test code
lines that open a branch (if/elif/except/case). The token is only sent in
the Authorization header and is never written anywhere.
"""
import concurrent.futures as cf
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import dupdetect

MAX_FILES = 40
MAX_BYTES = 400_000
API = "https://api.github.com"
BRANCH_RE = re.compile(r"^(if|elif|else if|\} else if|except|catch|case)\b")


def branch_density(files):
    code = branches = 0
    for f in files:
        path = f.get("filename", "")
        if not dupdetect.is_code(path) or dupdetect.is_test(path) or not f.get("patch"):
            continue
        for run in dupdetect.added_runs(f["patch"], dupdetect.ext_of(path)):
            for _ln, text in run:
                code += 1
                branches += 1 if BRANCH_RE.match(text) else 0
    return {"prod_code": code, "branch_lines": branches,
            "branch_pct": round(100.0 * branches / code, 1) if code else None}


def make_get(token):
    def get(path, params=None, raw=False):
        url = path if path.startswith("http") else API + path
        if params:
            url += ("&" if "?" in url else "?") + urllib.parse.urlencode(params)
        accept = "application/vnd.github.raw" if raw else "application/vnd.github+json"
        req = urllib.request.Request(url, headers={
            "Authorization": "Bearer " + token, "Accept": accept,
            "X-GitHub-Api-Version": "2022-11-28", "User-Agent": "dup999-readonly"})
        for attempt in range(3):
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    data = r.read()
                    link = r.headers.get("Link") or ""
                break
            except urllib.error.HTTPError as e:
                return {"__error__": e.code}, ""
            except (urllib.error.URLError, TimeoutError):
                if attempt == 2:
                    return {"__error__": "network"}, ""
                time.sleep(2 + 3 * attempt)
        return (data.decode("utf-8", "replace") if raw else json.loads(data)), link
    return get


def get_all(get, path):
    out, url, params = [], path, {"per_page": 100}
    for _ in range(30):
        data, link = get(url, params)
        if isinstance(data, dict):
            break
        out.extend(data)
        nxt = [p[p.find("<") + 1:p.find(">")] for p in link.split(",") if 'rel="next"' in p]
        if not nxt:
            break
        url, params = nxt[0], None
    return out


def load_branch(get, repo, spec):
    cmp_, _ = get("/repos/%s/compare/%s" % (repo, urllib.parse.quote(spec, safe="/:.~^")))
    if "__error__" in cmp_:
        return cmp_, []
    commits = cmp_.get("commits") or []
    head_sha = commits[-1]["sha"] if commits else cmp_["base_commit"]["sha"]
    pr = {"branch_mode": True, "head": {"sha": head_sha}, "user": {"login": ""}, "body": "",
          "head_commit_date": commits[-1]["commit"]["committer"]["date"] if commits else None}
    return pr, cmp_.get("files") or []


def load_pr(get, repo, num):
    if isinstance(num, str) and "..." in num:
        pr, files = load_branch(get, repo, num)
    else:
        pr, _ = get("/repos/%s/pulls/%d" % (repo, int(num)))
        files = [] if "__error__" in pr else get_all(get, "/repos/%s/pulls/%d/files" % (repo, int(num)))
    if "__error__" in pr:
        return pr, [], {}, [], 0
    head_sha = pr["head"]["sha"]
    code = [f for f in files if dupdetect.is_code(f["filename"]) and f.get("patch")
            and f.get("status") != "removed"]
    code.sort(key=lambda f: -f.get("additions", 0))
    head, skipped = {}, max(0, len(code) - MAX_FILES)
    for f in code[:MAX_FILES]:
        text, _ = get("/repos/%s/contents/%s" % (repo, urllib.parse.quote(f["filename"])),
                      {"ref": head_sha}, raw=True)
        if isinstance(text, dict) or len(text) > MAX_BYTES:
            skipped += 1
            continue
        head[f["filename"]] = text
    return pr, files, head, code, skipped


def measure_pr(get, spec):
    repo, num = spec["repo"], spec["number"]
    pr, files, head, code, skipped = load_pr(get, repo, num)
    if "__error__" in pr:
        return dict(spec, error=pr["__error__"])
    head_sha = pr["head"]["sha"]
    rec = dict(spec)
    rec.update({
        "title": pr["title"], "author": pr["user"]["login"], "state": pr["state"],
        "merged_at": pr.get("merged_at"), "created_at": pr["created_at"],
        "additions": pr["additions"], "deletions": pr["deletions"],
        "changed_files": pr["changed_files"], "head_sha": head_sha,
        "code_files": len(code), "head_files_read": len(head), "head_files_skipped": skipped,
        "k1": dupdetect.measure(files, head, 1, min_chars=30),
        "k2": dupdetect.measure(files, head, 2), "k3": dupdetect.measure(files, head, 3),
        "k4": dupdetect.measure(files, head, 4), "k6": dupdetect.measure(files, head, 6),
        "branches": branch_density(files),
    })
    for name in ("k1", "k2", "k3", "k6"):
        rec[name].pop("blocks", None)
    return rec


def main():
    token = open(sys.argv[1]).read().strip()
    specs = json.load(open(sys.argv[2]))
    get = make_get(token)
    with cf.ThreadPoolExecutor(6) as ex:
        recs = list(ex.map(lambda s: measure_pr(get, s), specs))
    json.dump(recs, open(sys.argv[3], "w"), indent=1)
    for r in recs:
        if "error" in r:
            print("ERROR", r["repo"], r["number"], r["error"])
            continue
        k4 = r["k4"]
        print("%-10s %-38s +%-5d code=%-4d dup_head=%-4d %5.1f%% max=%d" % (
            r["group"], "%s#%d" % (r["repo"].split("/")[1], r["number"]), r["additions"],
            k4["sig_added"], k4["dup_head"] or 0, k4["dup_head_pct"] or 0.0, k4["max_block"]))


if __name__ == "__main__":
    main()
