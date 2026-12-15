#!/usr/bin/env python3
"""Reflog-based delta: which remote-tracking refs moved after the 12 Dec 07:07 UTC fetch sweep, and what they brought in.
Read-only on the clones. Also compares origin/<default> with the live upstream (git ls-remote)."""
import json, os, subprocess, sys, calendar, time, concurrent.futures
REPOS = "/srv/qubes-lab/repos"
BASE_TS = calendar.timegm(time.strptime("2026-12-12T07:08:00Z", "%Y-%m-%dT%H:%M:%SZ"))
CUT_TS = calendar.timegm(time.strptime("2026-12-12T07:00:00Z", "%Y-%m-%dT%H:%M:%SZ"))
prev = json.load(open(sys.argv[1]))
OUT = sys.argv[2]
defaults = {m["repo"]: m.get("default") for m in prev["meta"]}
def git(repo, *a, timeout=120):
    try:
        r = subprocess.run(["git", "-C", repo] + list(a), capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout.strip(), r.stderr.strip()
    except subprocess.TimeoutExpired:
        return 124, "", "timeout"
def scan(name):
    repo = os.path.join(REPOS, name)
    res = {"repo": name, "default": defaults.get(name), "moved": [], "new_tags": []}
    rc, common, _ = git(repo, "rev-parse", "--git-common-dir")
    if rc != 0:
        res["error"] = "not a git repo"
        return res
    gd = common if os.path.isabs(common) else os.path.join(repo, common)
    logroot = os.path.join(gd, "logs", "refs", "remotes", "origin")
    for dp, dn, fn in os.walk(logroot):
        for f in fn:
            p = os.path.join(dp, f)
            branch = os.path.relpath(p, logroot)
            if branch == "HEAD":
                continue
            first_old = None
            last_new = None
            times = []
            for line in open(p, errors="replace"):
                head, _, msg = line.rstrip("\n").partition("\t")
                parts = head.split(" ")
                if len(parts) < 5:
                    continue
                old, new = parts[0], parts[1]
                try:
                    ts = int(parts[-2])
                except ValueError:
                    continue
                if ts >= BASE_TS:
                    if first_old is None:
                        first_old = old
                    last_new = new
                    times.append(ts)
            if first_old is None:
                continue
            rc, cur, _ = git(repo, "rev-parse", "-q", "--verify", "refs/remotes/origin/" + branch)
            entry = {"branch": branch, "old": first_old, "new": cur if rc == 0 else last_new, "exists": rc == 0,
                     "moved_at": [time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(t)) for t in times]}
            if first_old.strip("0") == "":
                entry["created"] = True
                entry["commits"] = []
            elif rc == 0:
                rc2, out, _ = git(repo, "log", "--format=%H%x09%cI%x09%aI%x09%an%x09%P%x09%s", first_old + ".." + cur)
                entry["commits"] = [l.split("\t") for l in out.splitlines() if l]
                rc3, back, _ = git(repo, "rev-list", "--count", cur + ".." + first_old)
                entry["rewound"] = back
            res["moved"].append(entry)
    # tags created after the cutoff (creatordate), informative for releases
    rc, out, _ = git(repo, "for-each-ref", "--sort=-creatordate", "--count=5", "--format=%(refname:short)%09%(creatordate:iso-strict)%09%(objectname:short)", "refs/tags")
    for l in out.splitlines():
        f = l.split("\t")
        if len(f) == 3 and f[1] >= "2026-12-12":
            res["new_tags"].append(f)
    # live upstream check
    d = res["default"]
    if d:
        rc, loc, _ = git(repo, "rev-parse", "refs/remotes/origin/" + d)
        rc, out, err = git(repo, "ls-remote", "origin", "refs/heads/" + d, timeout=60)
        res["local_tip"] = loc
        res["remote_tip"] = out.split()[0] if rc == 0 and out else None
        res["ls_remote_err"] = err if rc != 0 else None
    return res
names = sorted(n for n in os.listdir(REPOS) if os.path.isdir(os.path.join(REPOS, n)))
with concurrent.futures.ThreadPoolExecutor(max_workers=12) as ex:
    results = list(ex.map(scan, names))
json.dump(results, open(OUT, "w"), indent=1)
stale = [r for r in results if r.get("remote_tip") and r.get("local_tip") != r.get("remote_tip")]
unk = [r for r in results if r.get("default") and not r.get("remote_tip")]
print("repos", len(results), "stale_vs_upstream", len(stale), "ls_remote_failed", len(unk))
for r in stale:
    print("STALE", r["repo"], r["default"], r["local_tip"][:12], "->", r["remote_tip"][:12])
for r in unk:
    print("LSREMOTE-FAIL", r["repo"], (r.get("ls_remote_err") or "")[:120])
for r in results:
    for e in r["moved"]:
        tag = "DEFAULT" if e["branch"] == r["default"] else "other"
        print("MOVED %-40s %-7s %-28s %s..%s n=%s rewound=%s at=%s" % (r["repo"], tag, e["branch"], e["old"][:10], (e["new"] or "")[:10],
              len(e.get("commits") or []), e.get("rewound"), ",".join(e["moved_at"])))
        if e["branch"] == r["default"]:
            for c in e.get("commits") or []:
                print("      %s c=%s a=%s %s | %s" % (c[0][:12], c[1], c[2], c[3], c[5]))
    for t in r["new_tags"]:
        print("TAG   %-40s %s %s %s" % (r["repo"], t[0], t[1], t[2]))
