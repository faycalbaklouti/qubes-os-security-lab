#!/usr/bin/env python3
import subprocess
import sys

OLD_FIRST = "2e931e945edd7c43477793db6e6a3d280517f8f2"
BEN_ORIGINAL = "fe4b39ea34aaa0253c4ad8a160cd2ed35e53024f"
US = "133955468+faycalbaklouti@users.noreply.github.com"
old_head = sys.argv[1] if len(sys.argv) > 1 else "origin/pr1047"
new_head = sys.argv[2] if len(sys.argv) > 2 else "HEAD"


def git(*args, inp=None):
    return subprocess.run(["git", *args], input=inp, capture_output=True, check=True).stdout


def patch_id(commit):
    diff = git("diff-tree", "-p", "--full-index", commit)
    return git("patch-id", "--verbatim", inp=diff).split()[0].decode()


def meta(commit):
    return git("log", "-1", "--date=raw", "--format=%an <%ae> %ad", commit).decode().strip()


def message(commit):
    return git("cat-file", "commit", commit).split(b"\n\n", 1)[1]


old = git("rev-list", "--reverse", "origin/main.." + old_head).decode().split()
new = git("rev-list", "--reverse", "origin/main.." + new_head).decode().split()
print("old", len(old), "commits, new", len(new), "commits")
assert old[0] == OLD_FIRST, old[0]
ok = True
for o, n in zip(old[1:], new[2:]):
    same = (patch_id(o) == patch_id(n), meta(o) == meta(n), message(o) == message(n))
    ok &= all(same)
    print(o[:8], "->", n[:8], "patch-id", patch_id(n)[:8], "same patch/author+date/message:", same,
          git("log", "-1", "--format=%s", n).decode().strip())
print("ALL_SAME" if ok else "DIFFERENCES")
for n in new:
    if git("log", "-1", "--format=%ae", n).decode().strip() != US:
        print("foreign-authored:", n, meta(n))
        print("  vs original", BEN_ORIGINAL, "patch-id", patch_id(n) == patch_id(BEN_ORIGINAL),
              "author+date", meta(n) == meta(BEN_ORIGINAL), "message", message(n) == message(BEN_ORIGINAL))
        on_main = subprocess.run(["git", "merge-base", "--is-ancestor", BEN_ORIGINAL, "origin/main"]).returncode == 0
        print("  original on main:", on_main)
print("new head", new[-1], "tree", git("rev-parse", new[-1] + "^{tree}").decode().strip())
print(git("diff", "--stat", old_head, new_head).decode())
print("vs main, revision:", git("diff", "--shortstat", "origin/main", new_head).decode().strip())
print("vs main, PR head: ", git("diff", "--shortstat", "origin/main", old_head).decode().strip())
