#!/usr/bin/env python3
"""Merge checks for our open PRs against the moved upstream branches (scratch clones on aws2)."""
import ast, json, os, subprocess, sys
W = "/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214"
def git(repo, *a, check=False):
    r = subprocess.run(["git", "-C", os.path.join(W, "repos", repo)] + list(a), capture_output=True, text=True)
    return r.returncode, r.stdout, r.stderr
PLAN = {
  "qubes-core-admin": {"prs": [997, 999, 1000, 1006, 1007, 1010, 1011, 1014, 1015, 1016, 1017, 1018, 1019, 1021, 1022, 1023, 1024, 1025, 1026, 1029],
                       "bases": {"main": ("d6f47cb426bf", "origin/main"), "release4.3": ("a1bc31ab89", "origin/release4.3")}, "base_of": {1018: "release4.3"}},
  "qubes-core-vchan-xen": {"prs": [49], "bases": {"main": ("6a629c8bd911", "origin/main")}, "base_of": {}},
  "qubes-desktop-linux-manager": {"prs": [363, 365, 366, 368], "bases": {"main": ("c3585049d551", "origin/main")}, "base_of": {}},
}
def merge_tree(repo, base, head):
    rc, out, err = git(repo, "merge-tree", "--write-tree", "--name-only", "--no-messages", base, head)
    lines = out.strip().splitlines()
    tree = lines[0] if lines else None
    files = lines[1:] if rc == 1 else []
    return rc, tree, files, err.strip()
def dup_methods(src):
    out = []
    try:
        t = ast.parse(src)
    except SyntaxError as e:
        return ["SYNTAXERROR %s" % e]
    for node in ast.walk(t):
        if isinstance(node, ast.ClassDef):
            seen = {}
            for b in node.body:
                if isinstance(b, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    if b.name in seen:
                        out.append("%s.%s (lines %d and %d)" % (node.name, b.name, seen[b.name], b.lineno))
                    seen[b.name] = b.lineno
    return out
res = []
for repo, cfg in PLAN.items():
    for n in cfg["prs"]:
        bname = cfg["base_of"].get(n, "main")
        old, new = cfg["bases"][bname]
        head = "refs/remotes/pr/%d" % n
        rc, mb, _ = git(repo, "merge-base", new, head)
        mb = mb.strip()
        rc, behind, _ = git(repo, "rev-list", "--count", head + ".." + new)
        rc, ahead, _ = git(repo, "rev-list", "--count", new + ".." + head)
        rc_new, tree_new, cf_new, err_new = merge_tree(repo, new, head)
        rc_old, tree_old, cf_old, err_old = merge_tree(repo, old, head)
        rc, files, _ = git(repo, "diff", "--name-only", mb, head)
        prfiles = files.split()
        rc, upfiles, _ = git(repo, "diff", "--name-only", old, new)
        overlap = sorted(set(prfiles) & set(upfiles.split()))
        dups = {}
        if rc_new == 0 and tree_new:
            for f in prfiles:
                if f.endswith(".py") and "/tests/" in f:
                    rc, src, _ = git(repo, "show", tree_new + ":" + f)
                    d_m = dup_methods(src) if rc == 0 else []
                    rc, src_t, _ = git(repo, "show", new + ":" + f)
                    d_t = dup_methods(src_t) if rc == 0 else []
                    rc, src_h, _ = git(repo, "show", head + ":" + f)
                    d_h = dup_methods(src_h) if rc == 0 else []
                    newd = [d for d in d_m if d.split(" (")[0] not in {x.split(" (")[0] for x in d_t + d_h}]
                    if newd:
                        dups[f] = newd
        res.append({"repo": repo, "pr": n, "base": bname, "merge_base": mb[:12], "behind": int(behind), "ahead": int(ahead),
                    "conflict_new": rc_new != 0, "conflict_files_new": cf_new, "merged_tree": tree_new if rc_new == 0 else None,
                    "conflict_old": rc_old != 0, "conflict_files_old": cf_old, "files_overlap_with_upstream_delta": overlap,
                    "new_duplicate_test_methods_after_merge": dups, "err": err_new[:200]})
json.dump(res, open(os.path.join(W, "logs", "mergecheck.json"), "w"), indent=1)
for r in res:
    print("%-28s #%-5d base=%-10s mb=%s behind=%-3d ahead=%-2d conflict_new=%-5s conflict_old=%-5s overlap=%s%s%s" % (
        r["repo"], r["pr"], r["base"], r["merge_base"], r["behind"], r["ahead"], r["conflict_new"], r["conflict_old"], ",".join(r["files_overlap_with_upstream_delta"]) or "-",
        (" CONFLICT_FILES=" + ",".join(r["conflict_files_new"])) if r["conflict_new"] else "",
        (" DUP_TESTS=" + json.dumps(r["new_duplicate_test_methods_after_merge"])) if r["new_duplicate_test_methods_after_merge"] else ""))
