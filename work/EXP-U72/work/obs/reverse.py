import collections
import json

import rpm

DUMP = "/w/obs/dump"
FEDORA_KEY = "d0622462e99d6ad1"

installed = {}
for line in open("/w/obs/work-dom0-rpmqa-perf2bm.txt"):
    parts = line.rstrip("\n").split("|")
    if len(parts) == 7 and parts[0] != "gpg-pubkey" and FEDORA_KEY in parts[6]:
        installed[parts[0]] = (parts[1], parts[2], parts[3])

result = {}
for repo in ("q43-current", "q43-current-testing", "q43-security-testing", "q43-unstable"):
    best = {}
    for line in open(f"{DUMP}/{repo}.pkgs"):
        parts = line.rstrip("\n").split("|")
        if len(parts) != 5 or parts[4] == "src":
            continue
        name, epoch, version, release, _ = parts
        if name not in installed:
            continue
        evr = (epoch or "0", version, release)
        if rpm.labelCompare(evr, installed[name]) > 0 and (name not in best or rpm.labelCompare(evr, best[name]) > 0):
            best[name] = evr
    result[repo] = {n: {"qubes_signed": "%s:%s-%s" % best[n], "installed_fedora": "%s:%s-%s" % installed[n]}
                    for n in sorted(best)}
json.dump(result, open("/w/obs/reverse-report.json", "w"), indent=1)
for repo, names in result.items():
    print(f"{repo}: {len(names)} Fedora-signed installed packages outranked by a Qubes-signed build")
    for n in list(names)[:15]:
        print("   ", n, names[n]["installed_fedora"], "->", names[n]["qubes_signed"])
