#!/usr/bin/env python3
"""EXP-U27-ver: compare installed packages (rpm -qa lists) with the newest builds in the Qubes r4.3
repositories current + security-testing. usage: repo-compare.py dom0|vm INSTALLED_LIST"""
import gzip, subprocess, sys, time, urllib.request, xml.etree.ElementTree as ET
NS = {"r": "http://linux.duke.edu/metadata/repo", "c": "http://linux.duke.edu/metadata/common"}
kind, listing = sys.argv[1], sys.argv[2]
sub = "host/fc41" if kind == "dom0" else "vm/fc44"
REPOS = ["https://yum.qubes-os.org/r4.3/current/%s/" % sub, "https://yum.qubes-os.org/r4.3/security-testing/%s/" % sub]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "curl/8"}), timeout=90) as r:
        return r.read()


def decomp(name, data):
    if name.endswith(".gz"):
        return gzip.decompress(data)
    if name.endswith(".zst"):
        return subprocess.run(["zstd", "-dc"], input=data, capture_output=True, check=True).stdout
    if name.endswith(".xz"):
        import lzma
        return lzma.decompress(data)
    return data


def vercmp(a, b):
    return int(subprocess.run(["python3", "-c", "import sys, rpm; print(rpm.labelCompare((None, *sys.argv[1].rsplit('-', 1)), (None, *sys.argv[2].rsplit('-', 1))))", a, b], capture_output=True, text=True).stdout or 0)


newest = {}
for base in REPOS:
    md = ET.fromstring(get(base + "repodata/repomd.xml"))
    href = [d.find("r:location", NS).get("href") for d in md.findall("r:data", NS) if d.get("type") == "primary"][0]
    for p in ET.fromstring(decomp(href, get(base + href))).findall("c:package", NS):
        n = p.findtext("c:name", namespaces=NS)
        v = p.find("c:version", NS)
        evr = "%s-%s" % (v.get("ver"), v.get("rel"))
        t = int(p.find("c:time", NS).get("build"))
        if n not in newest or t > newest[n][1]:
            newest[n] = (evr, t, base.split("/")[4])
installed = dict(line.split() for line in open(listing) if len(line.split()) == 2)
print("== %s %s: %d installed packages, %d of them are in the Qubes current/security-testing repositories" % (
    time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), kind, len(installed), sum(1 for n in installed if n in newest)))
behind = [(n, installed[n], newest[n]) for n in sorted(installed) if n in newest and installed[n] != newest[n][0] and newest[n][1]]
same = sum(1 for n in installed if n in newest and installed[n] == newest[n][0])
print("same as the newest build: %d; different: %d" % (same, len(behind)))
for n, have, (new, t, repo) in behind:
    print("  %-40s installed %-28s newest %s (%s, built %s)" % (n, have, new, repo, time.strftime("%Y-%m-%d", time.gmtime(t))))
