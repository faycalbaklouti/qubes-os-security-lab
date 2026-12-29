#!/bin/bash
# Apply the final RFC patch to clean worktrees of staging, stable-4.19 and
# RELEASE-4.19.6 (git apply --check --whitespace=error, patch --fuzz=0 --dry-run, git am)
# and write the results to verification/upstream-apply-checks.json.
. <workdir>/env.sh
P=$W/upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch
cd $W/work/xen
rm -rf $W/work/chk-*
git worktree prune
python3 - "$W" "$P" <<'PY'
import json, subprocess, sys

W, patch = sys.argv[1], sys.argv[2]
bases = [("staging", "3f7532382465341db50c4055f23b0012cf10ed5f"),
         ("stable-4.19", "f671f965a5177551a0e9de482346ac0d71e114c5"),
         ("RELEASE-4.19.6", "54ee7c511ae7f5cac195cce271564a1a339ae99a")]


def run(cwd, *cmd):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr).strip()


rows = []
for name, sha in bases:
    wt = W + "/work/chk-" + name
    run(W + "/work/xen", "git", "worktree", "add", "-q", "--detach", wt, sha)
    rc_apply, _ = run(wt, "git", "apply", "--check", "--whitespace=error", patch)
    rc_patch, _ = run(wt, "patch", "-p1", "--fuzz=0", "--dry-run", "-s", "-i", patch)
    rc_am, _ = run(wt, "git", "am", "-q", patch)
    commit = run(wt, "git", "rev-parse", "HEAD")[1]
    tree = run(wt, "git", "rev-parse", "HEAD^{tree}")[1]
    numstat = run(wt, "git", "diff", "--numstat", "HEAD~1")[1]
    changed = run(wt, "git", "diff", "HEAD~1", "--", "tools/libs/light/libxl_pci.c")[1]
    added_removed = "\n".join(l for l in changed.splitlines()
                              if l[:1] in "+-" and not l.startswith(("+++", "---")))
    import hashlib
    rows.append({
        "base": name, "base_sha": sha,
        "git_apply_check_whitespace_error": "ok" if rc_apply == 0 else "FAILED",
        "patch_fuzz0_dry_run": "ok" if rc_patch == 0 else "FAILED",
        "git_am": "ok (no fuzz)" if rc_am == 0 else "FAILED",
        "result_commit": commit, "result_tree": tree, "numstat": numstat,
        "added_and_removed_lines_md5": hashlib.md5((added_removed + "\n").encode()).hexdigest(),
    })
    run(W + "/work/xen", "git", "worktree", "remove", "--force", wt)
json.dump(rows, open(W + "/verification/upstream-apply-checks.json", "w"), indent=2)
print(json.dumps(rows, indent=1))
PY
