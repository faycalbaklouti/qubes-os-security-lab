#!/usr/bin/env python3
import json
import re
import subprocess
import sys

sys.path.insert(0, "/srv/lanes/RESUBMIT-CODE-core-qrexec/ref/dup999")
import shape_check  # noqa: E402

LIVE = "/srv/lanes/RESUBMIT-CODE-core-qrexec/PR-263/live"
REPO_DIR = "/srv/lanes/RESUBMIT-CODE-core-qrexec/repo"
UPSTREAM = "QubesOS/qubes-core-qrexec"
NUMBER = 263


def git(*args):
    return subprocess.run(
        ["git", "-C", REPO_DIR, *args], capture_output=True, text=True, check=True
    ).stdout


def load(name):
    return json.load(open(f"{LIVE}/{name}"))


def local_files(base, head):
    files = []
    for line in git("diff", "--numstat", f"{base}..{head}").splitlines():
        added, deleted, path = line.split("\t")
        diff = git("diff", f"{base}..{head}", "--", path)
        patch = diff[diff.index("@@"):].rstrip("\n")
        files.append(
            {
                "filename": path,
                "status": "modified",
                "additions": int(added),
                "deletions": int(deleted),
                "patch": patch,
            }
        )
    return files


def make_get(base, head):
    def get(path, params=None, raw=False):
        if raw:
            name = re.sub(r"^/repos/[^/]+/[^/]+/contents/", "", path)
            return git("show", f"{params['ref']}:{name}"), ""
        if "/compare/" in path:
            sha = git("rev-parse", head).strip()
            date = git("show", "-s", "--format=%cI", head).strip()
            commit = {"sha": sha, "commit": {"committer": {"date": date}}}
            return {"commits": [commit], "files": local_files(base, head)}, ""
        if path.endswith(f"/pulls/{NUMBER}"):
            return load("pr.json"), ""
        for part in ("files", "reviews", "commits"):
            if path.endswith(f"/pulls/{NUMBER}/{part}"):
                return load(f"{part}.json"), ""
        return {"__error__": "offline: " + path}, ""

    return get


def main():
    mode = sys.argv[1]
    if mode == "pr":
        results = shape_check.check(make_get(None, None), UPSTREAM, NUMBER)
    else:
        base, head, body_file = sys.argv[2], sys.argv[3], sys.argv[4]
        results = shape_check.check(
            make_get(base, head),
            "local/fork",
            f"{base}...{head}",
            review_pr=(UPSTREAM, NUMBER),
            body_text=open(body_file).read(),
        )
    for level, name, detail in results:
        print("%-4s %-11s %s" % (level, name, detail))
    sys.exit(1 if any(level == "FAIL" for level, _n, _d in results) else 0)


if __name__ == "__main__":
    main()
