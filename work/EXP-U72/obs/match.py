import collections
import glob
import json
import os

import rpm

DUMP = "/w/obs/dump"
INSTALLED = "/w/obs/work-dom0-rpmqa-perf2bm.txt"
QUBES_KEY = "1c3d9b627f3fada4"
FEDORA_KEY = "d0622462e99d6ad1"

FLAGS = {"<": rpm.RPMSENSE_LESS, "<=": rpm.RPMSENSE_LESS | rpm.RPMSENSE_EQUAL,
         "=": rpm.RPMSENSE_EQUAL, ">=": rpm.RPMSENSE_GREATER | rpm.RPMSENSE_EQUAL,
         ">": rpm.RPMSENSE_GREATER}


def signer(sig):
    for key, label in ((QUBES_KEY, "qubes-4.3"), (FEDORA_KEY, "fedora-41")):
        if key in sig:
            return label
    return "none"


installed = collections.defaultdict(list)
with open(INSTALLED) as f:
    for line in f:
        parts = line.rstrip("\n").split("|")
        if len(parts) != 7 or parts[0] == "gpg-pubkey":
            continue
        name, epoch, version, release, arch, vendor, sig = parts
        installed[name].append({"evr": f"{epoch}:{version}-{release}", "arch": arch,
                                "vendor": vendor, "signer": signer(sig)})


def parse_dep(text):
    fields = text.split()
    if len(fields) == 1:
        return fields[0], 0, ""
    if len(fields) == 3 and fields[1] in FLAGS:
        return fields[0], FLAGS[fields[1]], fields[2]
    return None


def dep_matches(name, flags, evr, inst_evr):
    obs = rpm.ds((name, flags, evr), rpm.RPMTAG_OBSOLETENAME)
    prov = rpm.ds((name, rpm.RPMSENSE_EQUAL, inst_evr), rpm.RPMTAG_PROVIDENAME)
    return prov.Compare(obs) == 1


candidates = []
unparsed = []
stats = {}
for path in sorted(glob.glob(os.path.join(DUMP, "*.obs"))):
    repo = os.path.basename(path)[:-4]
    count = 0
    current = None
    with open(path) as f:
        for line in f:
            line = line.rstrip("\n")
            if not line:
                continue
            if line.startswith("@@"):
                nevra, _, vendor = line[2:].partition("|")
                current = (nevra, vendor)
                continue
            count += 1
            dep = parse_dep(line)
            if dep is None:
                unparsed.append((repo, current, line))
                continue
            name, flags, evr = dep
            if name not in installed or current is None:
                continue
            obsoleter = current[0]
            obsoleter_name = obsoleter.rsplit("-", 2)[0]
            for inst in installed[name]:
                if obsoleter_name == name:
                    continue
                if dep_matches(name, flags, evr, inst["evr"]):
                    candidates.append({"repo": repo, "obsoleter": obsoleter, "vendor": current[1],
                                       "obsoletes": line, "installed": f"{name}-{inst['evr']}.{inst['arch']}",
                                       "installed_vendor": inst["vendor"], "installed_signer": inst["signer"]})
    stats[repo] = count

same_name = []
for path in sorted(glob.glob(os.path.join(DUMP, "*.pkgs"))):
    repo = os.path.basename(path)[:-5]
    with open(path) as f:
        for line in f:
            parts = line.rstrip("\n").split("|")
            if len(parts) != 5:
                continue
            name, epoch, version, release, arch = parts
            for inst in installed.get(name, []):
                if inst["signer"] != "qubes-4.3" or not repo.startswith(("fedora", "updates")):
                    continue
                avail = (epoch or "0", version, release)
                e, vr = inst["evr"].split(":", 1)
                v, r = vr.rsplit("-", 1)
                if rpm.labelCompare(avail, (e, v, r)) > 0:
                    same_name.append({"repo": repo, "available": f"{name}-{epoch}:{version}-{release}.{arch}",
                                      "installed": f"{name}-{inst['evr']}", "installed_signer": inst["signer"]})

report = {"obsoletes_lines_per_repo": stats, "installed_names": len(installed),
          "obsoletes_candidates": candidates, "unparsed": unparsed[:50], "unparsed_count": len(unparsed),
          "fedora_outranks_qubes_signed_same_name": same_name}
with open("/w/obs/report.json", "w") as out:
    json.dump(report, out, indent=1)
print(json.dumps({"stats": stats, "candidates": len(candidates), "same_name": len(same_name),
                  "unparsed": len(unparsed)}, indent=1))
for c in candidates:
    print("CAND", c["repo"], c["obsoleter"], "|", c["obsoletes"], "->", c["installed"], c["installed_signer"])
for s in same_name:
    print("SAME", s)
