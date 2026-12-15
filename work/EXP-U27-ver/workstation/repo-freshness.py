#!/usr/bin/env python3
# EXP-U27-ver: newest versions of the packages under test in the Qubes r4.3 repositories (read from repodata on the L0 host)
import gzip, sys, urllib.request, xml.etree.ElementTree as ET, time, subprocess
NS = {"r": "http://linux.duke.edu/metadata/repo", "c": "http://linux.duke.edu/metadata/common"}
REPOS = {
  "dom0 current": "https://yum.qubes-os.org/r4.3/current/host/fc41/",
  "dom0 security-testing": "https://yum.qubes-os.org/r4.3/security-testing/host/fc41/",
  "dom0 current-testing": "https://yum.qubes-os.org/r4.3/current-testing/host/fc41/",
  "vm fc44 current": "https://yum.qubes-os.org/r4.3/current/vm/fc44/",
  "vm fc44 security-testing": "https://yum.qubes-os.org/r4.3/security-testing/vm/fc44/",
  "vm fc44 current-testing": "https://yum.qubes-os.org/r4.3/current-testing/vm/fc44/",
}
WANT = {"qubes-core-dom0", "qubes-core-dom0-linux", "qubes-core-qrexec-dom0", "qubes-db-dom0", "xen-runtime", "qubes-core-agent", "qubes-core-agent-networking", "qubes-core-agent-systemd", "qubes-db-vm", "qubes-core-qrexec-vm"}
def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "curl/8"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()
def decomp(name, data):
    if name.endswith(".gz"): return gzip.decompress(data)
    if name.endswith(".zst"):
        return subprocess.run(["zstd", "-dc"], input=data, capture_output=True, check=True).stdout
    if name.endswith(".xz"):
        import lzma; return lzma.decompress(data)
    return data
print("== %s repodata check" % time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
for label, base in REPOS.items():
    try:
        md = ET.fromstring(get(base + "repodata/repomd.xml"))
        rev = md.findtext("r:revision", namespaces=NS)
        href = [d.find("r:location", NS).get("href") for d in md.findall("r:data", NS) if d.get("type") == "primary"][0]
        prim = ET.fromstring(decomp(href, get(base + href)))
        best = {}
        for p in prim.findall("c:package", NS):
            n = p.findtext("c:name", namespaces=NS)
            if n not in WANT: continue
            v = p.find("c:version", NS)
            t = int(p.find("c:time", NS).get("build"))
            evr = "%s-%s" % (v.get("ver"), v.get("rel"))
            if n not in best or t > best[n][1]:
                best[n] = (evr, t)
        print("--- %s (revision %s)" % (label, rev))
        for n in sorted(best):
            print("  %-30s %s  built %s" % (n, best[n][0], time.strftime("%Y-%m-%d", time.gmtime(best[n][1]))))
        if not best: print("  (none of the watched packages)")
    except Exception as e:
        print("--- %s: ERROR %r" % (label, e))
