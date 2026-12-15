#!/usr/bin/env python3
"""List commits on each audited clone's origin/<default> since the cutoff (read-only)."""
import json, os, subprocess, sys
REPOS = "/srv/qubes-lab/repos"
CUT = "2026-12-12T07:00:00Z"
OUT = sys.argv[1]
def git(repo, *a):
    r = subprocess.run(["git", "-C", repo] + list(a), capture_output=True, text=True)
    return r.returncode, r.stdout.strip(), r.stderr.strip()
rows = []
meta = []
for name in sorted(os.listdir(REPOS)):
    repo = os.path.join(REPOS, name)
    if not os.path.isdir(repo):
        continue
    rc, top, _ = git(repo, "rev-parse", "--git-dir")
    if rc != 0:
        meta.append({"repo": name, "error": "not a git repo"})
        continue
    rc, head, _ = git(repo, "symbolic-ref", "-q", "refs/remotes/origin/HEAD")
    default = head.replace("refs/remotes/origin/", "") if rc == 0 and head else None
    if not default:
        for cand in ("main", "master", "staging", "release4.3", "trunk", "develop"):
            rc, _, _ = git(repo, "rev-parse", "-q", "--verify", "refs/remotes/origin/" + cand)
            if rc == 0:
                default = cand
                break
    rc, url, _ = git(repo, "remote", "get-url", "origin")
    gitdir = top if os.path.isabs(top) else os.path.join(repo, top)
    fh = os.path.join(gitdir, "FETCH_HEAD")
    fetch_mtime = os.path.getmtime(fh) if os.path.exists(fh) else None
    m = {"repo": name, "default": default, "url": url, "fetch_head_mtime": fetch_mtime}
    if not default:
        m["error"] = "no default branch found"
        meta.append(m)
        continue
    ref = "origin/" + default
    rc, tip, _ = git(repo, "rev-parse", ref)
    m["tip"] = tip
    rc, tipdate, _ = git(repo, "log", "-1", "--format=%cI", ref)
    m["tip_date"] = tipdate
    fmt = "%H%x09%cI%x09%aI%x09%an%x09%P%x09%s"
    rc, out, err = git(repo, "log", "--since=" + CUT, "--format=" + fmt, ref)
    since = [l.split("\t") for l in out.splitlines() if l]
    # commits that landed through a first-parent merge after the cutoff, even if their own dates are older
    rc, fp, _ = git(repo, "log", "--first-parent", "--since=" + CUT, "--format=%H%x09%P", ref)
    landed = {}
    for l in fp.splitlines():
        h, _, parents = l.partition("\t")
        ps = parents.split()
        if len(ps) > 1:
            rc, o2, _ = git(repo, "log", "--format=" + fmt, ps[0] + ".." + h)
            for l2 in o2.splitlines():
                f = l2.split("\t")
                landed[f[0]] = f
    seen = set()
    for f in since:
        seen.add(f[0])
        rows.append({"repo": name, "sha": f[0], "cdate": f[1], "adate": f[2], "author": f[3], "parents": f[4], "subject": f[5], "via": "since"})
    for h, f in landed.items():
        if h not in seen:
            rows.append({"repo": name, "sha": f[0], "cdate": f[1], "adate": f[2], "author": f[3], "parents": f[4], "subject": f[5], "via": "merged-after-cutoff"})
    # reflog of the remote-tracking ref: shows what the previous fetch saw
    rc, rl, _ = git(repo, "reflog", "show", "--date=iso-strict", "-n", "4", ref)
    m["reflog"] = rl.splitlines()
    m["n_since"] = len(since)
    m["n_landed_extra"] = len([h for h in landed if h not in seen])
    meta.append(m)
json.dump({"cutoff": CUT, "rows": rows, "meta": meta}, open(OUT, "w"), indent=1)
print("repos", len(meta), "with_commits", len([m for m in meta if m.get("n_since") or m.get("n_landed_extra")]), "rows", len(rows))
for m in meta:
    if m.get("error"):
        print("ERR", m["repo"], m["error"])
    elif m.get("n_since") or m.get("n_landed_extra"):
        print("%-45s %-10s since=%d extra_landed=%d tip=%s %s" % (m["repo"], m["default"], m["n_since"], m["n_landed_extra"], m["tip"][:12], m["tip_date"]))
