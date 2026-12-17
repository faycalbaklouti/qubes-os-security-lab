#!/usr/bin/env python3
import collections
import glob
import json
import os
import re
import rpm

DUMP = "/w/dump"
INSTALLED_FILE = "/w/logs/perf2bm-provides.txt"
QUBES_KEY = "1c3d9b627f3fada4"
FEDORA_KEY = "d0622462e99d6ad1"

FLAGS = {
    "<": rpm.RPMSENSE_LESS,
    "<=": rpm.RPMSENSE_LESS | rpm.RPMSENSE_EQUAL,
    "=": rpm.RPMSENSE_EQUAL,
    ">=": rpm.RPMSENSE_GREATER | rpm.RPMSENSE_EQUAL,
    ">": rpm.RPMSENSE_GREATER,
    "": 0,
}

def signer(sig):
    for key, label in ((QUBES_KEY, "qubes-4.3"), (FEDORA_KEY, "fedora-41")):
        if key in sig:
            return label
    return "other"

installed_pkgs = {}
provides_map = collections.defaultdict(list)

cur = None
with open(INSTALLED_FILE) as f:
    for line in f:
        line = line.rstrip("\n")
        if line.startswith("@@"):
            parts = line[2:].split("|")
            if len(parts) != 7 or parts[0] == "gpg-pubkey":
                cur = None
                continue
            name, epoch, ver, rel, arch, vendor, sig = parts
            cur = {
                "name": name,
                "evr": f"{epoch}:{ver}-{rel}",
                "evr_tuple": (epoch, ver, rel),
                "arch": arch,
                "vendor": vendor,
                "signer": signer(sig),
            }
            installed_pkgs.setdefault(name, []).append(cur)
        elif line.startswith("P|") and cur is not None:
            parts = line.split("|")
            if len(parts) == 4:
                _, pname, pflags, pver = parts
                provides_map[pname].append((cur["name"], cur["evr"], cur["signer"], FLAGS.get(pflags, 0), pver))

print(f"Loaded {sum(len(v) for v in installed_pkgs.values())} installed packages ({len(installed_pkgs)} unique names), {len(provides_map)} unique Provide names")

def parse_dep(text):
    text = text.strip()
    if not text:
        return None
    if text.startswith("("):
        return ("RICH", text)
    fields = text.split()
    if len(fields) == 1:
        return ("SIMPLE", fields[0], 0, "")
    if len(fields) == 3 and fields[1] in FLAGS:
        return ("SIMPLE", fields[0], FLAGS[fields[1]], fields[2])
    return None

def ds_overlap(obs_name, obs_flags, obs_evr, prov_name, prov_flags, prov_evr):
    obs = rpm.ds((obs_name, obs_flags, obs_evr), rpm.RPMTAG_OBSOLETENAME)
    prov = rpm.ds((prov_name, prov_flags, prov_evr), rpm.RPMTAG_PROVIDENAME)
    return prov.Compare(obs) == 1

obs_name_hits = []
obs_prov_hits = []
obs_unparsed = []
obs_stats = {}

for path in sorted(glob.glob(os.path.join(DUMP, "*.obs"))):
    repo = os.path.basename(path)[:-4]
    cnt = 0
    cur_nevra = None
    cur_vendor = None
    with open(path) as f:
        for line in f:
            line = line.rstrip("\n")
            if not line:
                continue
            if line.startswith("@@"):
                cur_nevra, _, cur_vendor = line[2:].partition("|")
                continue
            cnt += 1
            parsed = parse_dep(line)
            if parsed is None or parsed[0] != "SIMPLE":
                obs_unparsed.append((repo, cur_nevra, line))
                continue
            _, dep_name, dep_flags, dep_evr = parsed
            obsoleter_name = cur_nevra.rsplit("-", 2)[0]
            if dep_name in installed_pkgs and obsoleter_name != dep_name:
                for inst in installed_pkgs[dep_name]:
                    if ds_overlap(dep_name, dep_flags, dep_evr, dep_name, rpm.RPMSENSE_EQUAL, inst["evr"]):
                        obs_name_hits.append({
                            "repo": repo, "obsoleter": cur_nevra, "vendor": cur_vendor,
                            "obsoletes": line, "target_pkg": dep_name, "target_evr": inst["evr"],
                            "target_signer": inst["signer"],
                        })
            if dep_name in provides_map:
                for pkg_name, pkg_evr, pkg_signer, pflags, pver in provides_map[dep_name]:
                    if obsoleter_name == pkg_name:
                        continue
                    if ds_overlap(dep_name, dep_flags, dep_evr, dep_name, pflags, pver):
                        obs_prov_hits.append({
                            "repo": repo, "obsoleter": cur_nevra, "vendor": cur_vendor,
                            "obsoletes": line, "matched_provide": f"{dep_name} ({pver})",
                            "target_pkg": pkg_name, "target_evr": pkg_evr,
                            "target_signer": pkg_signer,
                        })
    obs_stats[repo] = cnt

obs_prov_unique = {}
for h in obs_prov_hits:
    key = (h["obsoleter"].rsplit("-", 2)[0], h["target_pkg"], h["obsoletes"])
    obs_prov_unique.setdefault(key, h)

print("\n=== OBSOLETES CHECK ===")
print("obsoletes lines per repo:", json.dumps(obs_stats, indent=1))
print(f"unparsed obsoletes: {len(obs_unparsed)}")
print(f"Obsoletes vs installed Name hits: {len(obs_name_hits)}")
for h in obs_name_hits[:30]:
    print("  NAME_HIT:", h)
print(f"Obsoletes vs installed Provides hits: {len(obs_prov_hits)} total, {len(obs_prov_unique)} unique (obsoleter_name, target_pkg, obs)")
for h in list(obs_prov_unique.values())[:60]:
    print("  PROV_HIT:", h)

def check_rich_supp(expr, installed_names, provs):
    cleaned = expr.strip()
    if cleaned.startswith("(") and cleaned.endswith(")"):
        inner = cleaned[1:-1]
    else:
        inner = cleaned
    parts = re.split(r'\s+(?:and|or|if|unless|else|with|without)\s+', inner)
    ops = re.findall(r'\s+(and|or|if|unless|else|with|without)\s+', inner)
    matched = []
    missing = []
    for p in parts:
        p = p.strip("() ")
        tok = p.split()[0] if p.split() else ""
        if tok in installed_names or tok in provs:
            matched.append(tok)
        else:
            missing.append(tok)
    if not ops or all(op == "and" for op in ops):
        return len(missing) == 0 and len(matched) > 0, matched, missing
    if any(op == "or" for op in ops):
        return len(matched) > 0, matched, missing
    return False, matched, missing

supp_hits = []
supp_rich = []
supp_stats = {}

for path in sorted(glob.glob(os.path.join(DUMP, "*.supp"))):
    repo = os.path.basename(path)[:-5]
    cnt = 0
    cur_nevra = None
    cur_vendor = None
    with open(path) as f:
        for line in f:
            line = line.rstrip("\n")
            if not line:
                continue
            if line.startswith("@@"):
                cur_nevra, _, cur_vendor = line[2:].partition("|")
                continue
            cnt += 1
            pkg_name = cur_nevra.rsplit("-", 2)[0]
            if pkg_name in installed_pkgs:
                continue
            parsed = parse_dep(line)
            if parsed is None:
                continue
            if parsed[0] == "SIMPLE":
                _, dep_name, dep_flags, dep_evr = parsed
                if dep_name in provides_map:
                    for tgt_pkg, tgt_evr, tgt_signer, pflags, pver in provides_map[dep_name]:
                        if ds_overlap(dep_name, dep_flags, dep_evr, dep_name, pflags, pver):
                            supp_hits.append({
                                "repo": repo, "pkg": cur_nevra, "pkg_name": pkg_name,
                                "vendor": cur_vendor, "supplements": line,
                                "matched_installed": tgt_pkg, "target_signer": tgt_signer,
                            })
                            break
            elif parsed[0] == "RICH":
                ok, matched, missing = check_rich_supp(parsed[1], installed_pkgs, provides_map)
                if ok:
                    supp_rich.append({
                        "repo": repo, "pkg": cur_nevra, "pkg_name": pkg_name,
                        "vendor": cur_vendor, "supplements": line, "matched": matched,
                    })
    supp_stats[repo] = cnt

supp_uniq = {}
for h in supp_hits:
    supp_uniq.setdefault(h["pkg_name"], h)
supp_rich_uniq = {}
for h in supp_rich:
    supp_rich_uniq.setdefault(h["pkg_name"], h)

print("\n=== SUPPLEMENTS CHECK (NOT ALREADY INSTALLED IN DOM0) ===")
print("supplements lines per repo:", json.dumps(supp_stats, indent=1))
print(f"Simple Supplements matching stock dom0: {len(supp_hits)} total, {len(supp_uniq)} unique package names")
for k in sorted(supp_uniq)[:80]:
    h = supp_uniq[k]
    print(f"  SUPP_SIMPLE: {h['repo']} | {h['pkg']} | Supp: {h['supplements']} -> {h['matched_installed']}")
print(f"Rich Supplements potentially matching stock dom0: {len(supp_rich)} total, {len(supp_rich_uniq)} unique package names")
for k in sorted(supp_rich_uniq)[:80]:
    h = supp_rich_uniq[k]
    print(f"  SUPP_RICH: {h['repo']} | {h['pkg']} | Supp: {h['supplements']} -> {h['matched']}")

out = {
    "obs_stats": obs_stats,
    "obs_name_hits": obs_name_hits,
    "obs_prov_hits_unique": list(obs_prov_unique.values()),
    "obs_unparsed_count": len(obs_unparsed),
    "supp_stats": supp_stats,
    "supp_simple_unique_count": len(supp_uniq),
    "supp_simple_unique": list(supp_uniq.values()),
    "supp_rich_unique_count": len(supp_rich_uniq),
    "supp_rich_unique": list(supp_rich_uniq.values()),
}
with open("/w/logs/meta_verify.json", "w") as f:
    json.dump(out, f, indent=1)
