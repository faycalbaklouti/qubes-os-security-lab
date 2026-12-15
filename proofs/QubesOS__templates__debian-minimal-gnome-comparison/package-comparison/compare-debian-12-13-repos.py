#!/usr/bin/env python3
"""Compare the Qubes OS R4.3 VM package sets for Debian 12 (bookworm) and Debian 13 (trixie).

Reads the stable and security-testing indices of deb.qubes-os.org/r4.3/vm, takes the
highest version of each package, drops the +deb12uN / +deb13uN suffix and prints which
packages differ. Needs python3 and dpkg (for version ordering).
"""
import gzip
import re
import subprocess
import time
import urllib.request

BASE = "https://deb.qubes-os.org/r4.3/vm/dists"


def newer(a, b):
    return subprocess.run(["dpkg", "--compare-versions", a, "gt", b]).returncode == 0


def highest(codename):
    best = {}
    for dist in (codename, codename + "-securitytesting"):
        url = f"{BASE}/{dist}/main/binary-amd64/Packages.gz"
        text = gzip.decompress(urllib.request.urlopen(url, timeout=120).read()).decode(errors="replace")
        count = 0
        for stanza in text.split("\n\n"):
            fields = dict(l.split(": ", 1) for l in stanza.splitlines() if ": " in l and not l.startswith(" "))
            name, version = fields.get("Package"), fields.get("Version")
            if not name:
                continue
            count += 1
            if name not in best or newer(version, best[name]):
                best[name] = version
        print(f"{dist}: {count} package entries")
    return best


def upstream(version):
    return re.sub(r"\+deb1[23]u\d+$", "", version)


print(time.strftime("run %Y-%m-%dT%H:%M:%SZ", time.gmtime()))
bookworm, trixie = highest("bookworm"), highest("trixie")
both = sorted(set(bookworm) & set(trixie))
same = [p for p in both if upstream(bookworm[p]) == upstream(trixie[p])]
different = [p for p in both if p not in same]
print(f"packages in both: {len(both)}; same upstream version: {len(same)}; different: {len(different)}")
print(f"only in trixie: {len(set(trixie) - set(bookworm))}; only in bookworm: {len(set(bookworm) - set(trixie))}")
print("different versions (bookworm | trixie):")
for p in different:
    print(f"  {p}: {bookworm[p]} | {trixie[p]}")
print("only in trixie:")
for p in sorted(set(trixie) - set(bookworm)):
    print(f"  {p} {trixie[p]}")
print("only in bookworm:")
for p in sorted(set(bookworm) - set(trixie)):
    print(f"  {p} {bookworm[p]}")
print("core packages (bookworm | trixie):")
for p in ("qubes-core-agent", "qubes-core-qrexec", "qubes-utils", "libqubes-pure0", "qubes-gui-agent", "qubesdb-vm",
          "qubes-input-proxy-sender", "qubes-usb-proxy", "qubes-gpg-split", "qubes-vm-dependencies"):
    print(f"  {p}: {bookworm.get(p, '-')} | {trixie.get(p, '-')}")
