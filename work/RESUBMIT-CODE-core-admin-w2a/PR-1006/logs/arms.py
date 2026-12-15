#!/usr/bin/env python3
import json
import pathlib
import subprocess
import sys

SRC = pathlib.Path("/srv/lanes/RESUBMIT-CODE-core-admin-w2a/src")
REPO = SRC / "qubes-core-admin"


def git(*args, cwd=REPO):
    return subprocess.run(
        ["git", *args], cwd=cwd, check=True, capture_output=True, text=True
    ).stdout.strip()


def pytest(tree, tests):
    cmd = [
        "podman", "exec", "-w", "/w/wt/" + tree.name,
        "-e", "QUBES_TEST_SKIP_DEP=1", "-e", "QUBES_TEST=1",
        "-e", "PYTHONPATH=test-packages:/w/qubes-core-qrexec",
        "w2a-fc41", "python3", "-m", "pytest", "-q", "-p", "no:cacheprovider",
        "-rf", *tests,
    ]
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
    keep = [
        line
        for line in out.splitlines()
        if line.startswith(("FAILED", "E  ", ">"))
        or " passed" in line
        or " failed" in line
        or " error" in line
    ]
    return "\n".join("    " + line for line in keep[-14:])


def main():
    spec = json.load(open(sys.argv[1]))
    branch, base = spec["branch"], spec["base"]
    tests, code = spec["tests"], spec["code"]
    tree = SRC / "wt" / ("arms-" + spec["id"])
    subprocess.run(
        ["git", "worktree", "remove", "--force", str(tree)],
        cwd=REPO, capture_output=True,
    )
    git("worktree", "add", "-q", "--detach", str(tree), branch)
    try:
        subprocess.run(
            ["podman", "exec", "-w", "/w/wt/" + tree.name, "w2a-fc41", "python3",
             "setup.py", "-q", "egg_info", "--egg-base", "test-packages"],
            check=True, capture_output=True,
        )
        print("commit under test: {} (tree {}) on {} {}".format(
            git("rev-parse", branch), git("rev-parse", branch + "^{tree}"),
            base, git("rev-parse", "--short", base),
        ))
        print("--- arm 2, fix: the branch")
        print(pytest(tree, tests))
        git("checkout", "-q", base, "--", *code, cwd=tree)
        print("--- arm 1, base: the tests of the branch on {}'s {}".format(
            base, ", ".join(code)))
        print(pytest(tree, tests))
        git("checkout", "-q", branch, "--", *code, cwd=tree)
        git("-c", "user.name=arms", "-c", "user.email=arms@localhost",
            "revert", "--no-commit", "HEAD", cwd=tree)
        git("checkout", "-q", branch, "--", *spec["test_files"], cwd=tree)
        print("--- arm 3, reverted: git revert of the commit, tests kept")
        print(pytest(tree, tests))
        git("reset", "-q", "--hard", branch, cwd=tree)
        for name, path, old, new in spec["mutations"]:
            target = tree / path
            text = target.read_text()
            if text.count(old) != 1:
                print("--- mutation: {}: ANCHOR FOUND {} TIMES".format(
                    name, text.count(old)))
                continue
            target.write_text(text.replace(old, new))
            print("--- mutation: " + name)
            print(pytest(tree, tests))
            git("checkout", "-q", branch, "--", path, cwd=tree)
        print("--- the branch again, unchanged")
        print(pytest(tree, tests))
    finally:
        subprocess.run(
            ["git", "worktree", "remove", "--force", str(tree)],
            cwd=REPO, capture_output=True,
        )


main()
