#!/usr/bin/python3
"""Run utils/updates-upload-repo and utils/cleanup-updates-status of origin/main
and of the branch on a snapshot of the real issues of QubesOS/updates-status.

GitHub and the signing are stubbed. Usage: compare_real_data.py REPO SNAPSHOT.json
"""

import contextlib
import importlib.machinery
import importlib.util
import io
import json
import subprocess
import sys
import tempfile
from pathlib import Path

BUILDERS = ("qubesos-bot", "qubesos-secondary-bot", "fepitre-bot")
repo = Path(sys.argv[1])
snapshot = json.load(open(sys.argv[2]))
excluded = {i["number"] for i in snapshot if i["author"]["login"] not in BUILDERS}


def load(tag, name, text):
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / name
        path.write_text(text)
        modname = f"{tag}_{name.replace('-', '_')}"
        loader = importlib.machinery.SourceFileLoader(modname, str(path))
        spec = importlib.util.spec_from_loader(modname, loader)
        mod = importlib.util.module_from_spec(spec)
        loader.exec_module(mod)
    return mod


def base_text(name):
    return subprocess.run(
        ["git", "-C", str(repo), "show", f"origin/main:utils/{name}"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout


def nodes():
    return [
        {
            "body": i["body"],
            "number": i["number"],
            "createdAt": i["created_at"],
            "title": i["title"],
            "id": i["node_id"],
            "author": i["author"],
            "labels": {"nodes": [{"name": n} for n in i["labels"]]},
            "reactions": {"nodes": []},
        }
        for i in snapshot
    ]


def run(mod, argv):
    done = []
    response = {
        "data": {
            "resource": {
                "issues": {
                    "edges": [{"node": n, "cursor": "c"} for n in nodes()],
                    "pageInfo": {"hasNextPage": False},
                }
            }
        }
    }
    mod.graphql = lambda query: json.dumps(response)
    mod.sign_command = lambda cmd: "SIGNED[" + cmd + "]"
    mod.comment_issue = lambda issue_id, no, body, *a, **kw: done.append(
        ("comment", no, body)
    )
    mod.close_issue = lambda issue_id, no, *a, **kw: done.append(("close", no))
    sys.argv = list(argv)
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        mod.main()
    return out.getvalue(), done


def without_excluded(text):
    # the script of origin/main also looks at the issues of other authors
    return "\n".join(
        line
        for line in text.splitlines()
        if not any(line.startswith(f"Issue {n} ") for n in excluded)
    )


def compare(name, argvs):
    same = 0
    for argv in argvs:
        old_out, old_done = run(load("old", name, base_text(name)), [name, *argv])
        new_out, new_done = run(
            load("new", name, (repo / "utils" / name).read_text()), [name, *argv]
        )
        label = f"{name} {' '.join(argv)}"
        if without_excluded(old_out) == new_out.rstrip("\n") and old_done == new_done:
            same += 1
            print(
                f"SAME   {label}  ({len(new_done)} actions, "
                f"{len(new_out.splitlines())} output lines)"
            )
        else:
            print(f"DIFFER {label}")
            print(f"  old: {old_out!r:.300} {old_done!r:.200}")
            print(f"  new: {new_out!r:.300} {new_done!r:.200}")
    return same, len(argvs)


releases = sorted(
    {i["title"].split("(")[-1].rstrip(")") for i in snapshot if "(" in i["title"]}
)
upload_argvs = []
for release in releases:
    for repo_name in (
        "current",
        "security-testing",
        "templates-itl",
        "templates-community",
    ):
        upload_argvs.append([release, repo_name, "--list"])
        upload_argvs.append([release, repo_name, "--all", "--days", "0"])
upload_argvs += [
    ["r4.3", "current", "--list", "--dists", "vm-fc43"],
    ["r4.3", "current", "--all", "--days", "0", "--dists", "vm-fc43"],
    ["r4.3", "templates-itl", "--all", "--days", "0", "--dists", "fedora-45-minimal"],
    ["r4.3", "current", "--days", "0", "--components", "core-admin", "gui-daemon"],
]
cleanup_argvs = [["--dry-run"], []]

total_same = total = 0
for name, argvs in (
    ("updates-upload-repo", upload_argvs),
    ("cleanup-updates-status", cleanup_argvs),
):
    s, t = compare(name, argvs)
    total_same += s
    total += t
print(f"releases compared: {releases}")
print(
    f"\n{total_same}/{total} runs identical between origin/main and the branch "
    f"on {len(snapshot)} real issues "
    f"(issues of other authors left out of the old output: {sorted(excluded)})"
)
sys.exit(0 if total_same == total else 1)
