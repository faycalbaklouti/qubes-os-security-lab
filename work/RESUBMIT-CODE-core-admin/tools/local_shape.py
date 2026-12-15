#!/usr/bin/env python3
"""Run shape_check.py's diff checks on a local git range (no GitHub access).

usage: local_shape.py <repo dir> <base> <head>

The limits and the counting come from shape_check.py and dupdetect.py of the
#999 root-cause study, imported unchanged; only the input differs: the file
list is built from `git diff` instead of the GitHub API. The review-gap,
words and lead checks need the pull request and are left to the judge.
"""
import re
import subprocess
import sys

import dupdetect

LIMIT_SIZE = 30
LIMIT_TEST_RATIO = 3.0
PRIVATE_RE = re.compile(r"(?<!self)\._[a-z]\w*")


def git(repo, *args):
    return subprocess.run(
        ["git", "-C", repo, *args], check=True, capture_output=True, text=True
    ).stdout


def load(repo, base, head):
    files, texts = [], {}
    for line in git(repo, "diff", "--numstat", base, head).splitlines():
        added, removed, name = line.split("\t")
        patch = git(repo, "diff", "--no-color", base, head, "--", name)
        patch = patch[patch.index("\n@@") + 1:] if "\n@@" in patch else ""
        files.append(
            {
                "filename": name,
                "additions": int(added),
                "deletions": int(removed),
                "patch": patch,
            }
        )
        texts[name] = git(repo, "show", "%s:%s" % (head, name))
    return files, texts


def check(files, head):
    out = []
    k4 = dupdetect.measure(files, head, 4)
    k1 = dupdetect.measure(files, head, 1, min_chars=30)
    prod_files = [
        f
        for f in files
        if dupdetect.is_code(f["filename"])
        and not dupdetect.is_test(f["filename"])
    ]
    test_files = [
        f
        for f in files
        if dupdetect.is_code(f["filename"]) and dupdetect.is_test(f["filename"])
    ]
    size = sum(f["additions"] + f["deletions"] for f in prod_files)
    out.append(
        (
            "WARN" if size > LIMIT_SIZE else "ok",
            "size",
            "%d changed non-test code lines (limit %d without a written reason)"
            % (size, LIMIT_SIZE),
        )
    )
    prod, test = k4["prod"]["sig_added"], k4["test"]["sig_added"]
    ratio = test / prod if prod else 0.0
    over = ratio > LIMIT_TEST_RATIO and test > 60
    out.append(
        (
            "FAIL" if over else "ok",
            "test-ratio",
            "%d test code lines for %d non-test code lines (%.1f, limit %.1f)"
            % (test, prod, ratio, LIMIT_TEST_RATIO),
        )
    )
    copies = [b for b in k4["blocks"] if b["kind"] == "prod"]
    out.append(
        (
            "WARN" if copies else "ok",
            "prod-copy",
            "; ".join(
                "%s:%d-%d also at %s"
                % (b["file"], b["start"], b["end"], ", ".join(b["also_at"][:2]))
                for b in copies[:4]
            )
            or "no copied block in non-test code",
        )
    )
    tcopies = [
        b
        for b in k4["blocks"]
        if b["kind"] == "test"
        and b["code_lines"] >= 5
        and len(b["also_at"]) >= 2
    ]
    out.append(
        (
            "WARN" if tcopies else "ok",
            "test-copy",
            "; ".join(
                "%s:%d-%d (%d lines, %d places)"
                % (
                    b["file"],
                    b["start"],
                    b["end"],
                    b["code_lines"],
                    len(b["also_at"]) + 1,
                )
                for b in tcopies[:4]
            )
            or "no test block written three times",
        )
    )
    stmts = [
        b for b in k1["blocks"] if b["kind"] == "prod" and len(b["also_at"]) >= 2
    ]
    out.append(
        (
            "WARN" if stmts else "ok",
            "same-stmt",
            "; ".join(
                "%s:%d `%s`" % (b["file"], b["start"], b["first_line"][:50])
                for b in stmts[:4]
            )
            or "no statement written three times in non-test code",
        )
    )
    removed = sum(f["deletions"] for f in test_files)
    out.append(
        (
            "WARN" if removed else "ok",
            "old-tests",
            "%d lines removed from existing test files; say why in one sentence"
            % removed
            if removed
            else "existing tests untouched",
        )
    )
    private = 0
    for f in test_files:
        for run in dupdetect.added_runs(
            f.get("patch"), dupdetect.ext_of(f["filename"])
        ):
            private += sum(1 for _ln, text in run if PRIVATE_RE.search(text))
    out.append(
        (
            "WARN" if private > 5 else "ok",
            "private",
            "%d added test lines use _private names (test behaviour instead)"
            % private,
        )
    )
    return out


def main():
    repo, base, head = sys.argv[1:4]
    files, texts = load(repo, base, head)
    print("range %s..%s" % (git(repo, "rev-parse", base).strip()[:12],
                            git(repo, "rev-parse", head).strip()[:12]))
    print("shortstat:%s" % git(repo, "diff", "--shortstat", base, head).rstrip())
    results = check(files, texts)
    for level, name, detail in results:
        print("%-4s %-11s %s" % (level, name, detail))
    sys.exit(1 if any(level == "FAIL" for level, _n, _d in results) else 0)


if __name__ == "__main__":
    main()
