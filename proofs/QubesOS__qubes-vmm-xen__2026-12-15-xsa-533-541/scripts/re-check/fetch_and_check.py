#!/usr/bin/env python3
import datetime
import gzip
import hashlib
import json
import os
import re
import subprocess
import urllib.request
import xml.etree.ElementTree as ET

W = "./work"
XSA_DIR = f"{W}/xsa"
os.makedirs(f"{XSA_DIR}/adv", exist_ok=True)
os.makedirs(f"{XSA_DIR}/patches", exist_ok=True)
os.makedirs(f"{W}/logs", exist_ok=True)

now_utc = datetime.datetime.now(datetime.timezone.utc).isoformat()
boot_id = open("/proc/sys/kernel/random/boot_id").read().strip()
print(f"TIMESTAMP_UTC: {now_utc}")
print(f"HOST: {os.uname().nodename} BOOT_ID: {boot_id}")

def fetch(url, dest=None):
    req = urllib.request.Request(url, headers={"User-Agent": "qubes-audit-ver/1.0"})
    with urllib.request.urlopen(req, timeout=30) as r:
        data = r.read()
    if dest:
        with open(dest, "wb") as f:
            f.write(data)
    return data

print("\n=== 1. XENBITS XSA-533, 534, 536-541 ===")
xsa_raw = fetch("https://xenbits.xen.org/xsa/xsa.json", f"{XSA_DIR}/xsa.json")
xsa_list = json.loads(xsa_raw)[0]["xsas"]
by_id = {int(x["xsa"]): x for x in xsa_list if str(x.get("xsa", "")).isdigit()}

targets = [533, 534, 536, 537, 538, 539, 540, 541]
for n in targets:
    entry = by_id.get(n)
    print(f"\n--- XSA-{n} ---")
    if not entry:
        print("NOT IN xsa.json!")
        continue
    print("title:", entry.get("title"))
    print("cves:", entry.get("cve"))
    print("public_time:", entry.get("public_time"), "embargo:", entry.get("embargo"), "version:", entry.get("version"))
    print("files:", json.dumps(entry.get("files", [])))
    adv_bytes = fetch(f"https://xenbits.xen.org/xsa/advisory-{n}.txt", f"{XSA_DIR}/adv/advisory-{n}.txt")
    adv_txt = adv_bytes.decode("utf-8", errors="replace")
    adv_sha = hashlib.sha256(adv_bytes).hexdigest()
    print(f"advisory-{n}.txt sha256={adv_sha} bytes={len(adv_bytes)}")
    expected_hashes = {}
    for m in re.finditer(r"([0-9a-f]{64})\s+(xsa\d+[^\s]*)", adv_txt):
        expected_hashes[m.group(2)] = m.group(1)
    patch_names = []
    for f in entry.get("files", []):
        if f["name"] not in patch_names:
            patch_names.append(f["name"])
    for pname in expected_hashes:
        if pname not in patch_names:
            patch_names.append(pname)
    for pname in patch_names:
        pbytes = fetch(f"https://xenbits.xen.org/xsa/{pname}", f"{XSA_DIR}/patches/{pname}")
        psha = hashlib.sha256(pbytes).hexdigest()
        exp = expected_hashes.get(pname)
        status = "MATCH" if exp == psha else f"MISMATCH(exp={exp})"
        print(f"  patch {pname}: sha256={psha} {status} bytes={len(pbytes)}")

print("\n=== 2. QUBES SECURITY PAGES (/security/xsa/ & /security/qsb/) ===")
xsa_page = fetch("https://www.qubes-os.org/security/xsa/", f"{W}/logs/qubes-xsa.html").decode("utf-8", errors="replace")
qsb_page = fetch("https://www.qubes-os.org/security/qsb/", f"{W}/logs/qubes-qsb.html").decode("utf-8", errors="replace")
for n in [524, 525, 533, 534, 535, 536, 537, 538, 539, 540, 541, 543, 544, 545, 546, 547, 548, 549, 550, 551]:
    m = re.search(rf"XSA-{n}\b[^<]*(?:<[^>]+>[^<]*){{0,8}}", xsa_page)
    if m:
        snippet = re.sub(r"<[^>]+>", " ", m.group(0))
        snippet = re.sub(r"\s+", " ", snippet).strip()
        print(f"  XSA-{n}: {snippet[:140]}")
    else:
        print(f"  XSA-{n}: NOT LISTED")
qsbs = sorted(set(re.findall(r"QSB-\d+", qsb_page)), key=lambda s: int(s.split("-")[1]))
print("  Latest QSBs on /security/qsb/:", qsbs[-5:])

print("\n=== 3. UPSTREAM GIT LS-REMOTE ===")
repos = [
    ("QubesOS/qubes-vmm-xen", "https://github.com/QubesOS/qubes-vmm-xen.git", ["refs/heads/release4.3", "refs/heads/main"]),
    ("QubesOS/qubes-secpack", "https://github.com/QubesOS/qubes-secpack.git", ["refs/heads/main"]),
    ("QubesOS/qubes-linux-kernel", "https://github.com/QubesOS/qubes-linux-kernel.git", ["refs/heads/main", "refs/heads/stable-6.18", "refs/heads/stable-6.12"]),
    ("QubesOS/qubes-vmm-xen-stubdom-linux", "https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux.git", ["refs/heads/release4.3", "refs/heads/main"]),
    ("xen.git", "https://xenbits.xenproject.org/git-http/xen.git", [
        "refs/heads/staging", "refs/heads/master",
        "refs/heads/staging-4.22", "refs/heads/stable-4.22",
        "refs/heads/staging-4.21", "refs/heads/stable-4.21",
        "refs/heads/staging-4.20", "refs/heads/stable-4.20",
        "refs/heads/staging-4.19", "refs/heads/stable-4.19",
        "refs/heads/stable-4.18", "refs/heads/stable-4.17",
    ]),
]
for name, url, refs in repos:
    out = subprocess.check_output(["git", "ls-remote", url] + refs, text=True, timeout=60)
    print(f"--- {name} ---")
    print(out.strip())

print("\n=== 4. YUM REPODATA CHECK ===")
yum_repos = [
    ("r4.3/current/dom0/fc41", "https://yum.qubes-os.org/r4.3/current/dom0/fc41"),
    ("r4.3/security-testing/dom0/fc41", "https://yum.qubes-os.org/r4.3/security-testing/dom0/fc41"),
    ("r4.3/current-testing/dom0/fc41", "https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41"),
    ("rdevel/current-testing/host/fc41", "https://yum.qubes-os.org/rdevel/current-testing/host/fc41"),
]
pkg_interest = {"xen-hypervisor", "xen-libs", "xen-runtime", "xen-hvm-stubdom-linux", "kernel", "kernel-latest", "libvirt-daemon-driver-libxl"}
for label, base in yum_repos:
    print(f"--- yum {label} ---")
    repomd = fetch(f"{base}/repodata/repomd.xml")
    root = ET.fromstring(repomd)
    ns = {"r": "http://linux.duke.edu/metadata/repo"}
    prim_href = None
    prim_ts = None
    for d in root.findall("r:data", ns):
        if d.attrib.get("type") == "primary":
            prim_href = d.find("r:location", ns).attrib["href"]
            ts_el = d.find("r:timestamp", ns)
            prim_ts = int(ts_el.text) if ts_el is not None else None
    ts_str = datetime.datetime.fromtimestamp(prim_ts, datetime.timezone.utc).isoformat() if prim_ts else "?"
    print(f"  primary={prim_href} timestamp={ts_str}")
    pdata = fetch(f"{base}/{prim_href}")
    if prim_href.endswith(".gz"):
        pxml = gzip.decompress(pdata)
    elif prim_href.endswith(".zst"):
        pxml = subprocess.check_output(["zstd", "-dc"], input=pdata)
    else:
        pxml = pdata
    proot = ET.fromstring(pxml)
    cns = {"c": "http://linux.duke.edu/metadata/common"}
    found = {}
    for pkg in proot.findall("c:package", cns):
        pname = pkg.find("c:name", cns).text
        if pname in pkg_interest:
            ver_el = pkg.find("c:version", cns)
            time_el = pkg.find("c:time", cns)
            evr = f"{ver_el.attrib.get('epoch','0')}:{ver_el.attrib['ver']}-{ver_el.attrib['rel']}"
            btime = int(time_el.attrib.get("build", "0")) if time_el is not None else 0
            found.setdefault(pname, []).append((btime, evr))
    for pname in sorted(found):
        items = sorted(found[pname], key=lambda x: x[0])[-3:]
        fmt = ", ".join(f"{evr} (built {datetime.datetime.fromtimestamp(bt, datetime.timezone.utc).strftime('%Y-%m-%d %H:%M UTC')})" for bt, evr in items)
        print(f"  {pname}: {fmt}")

print("\n=== 5. ANONYMOUS GITHUB CHECK (QubesOS/qubes-vmm-xen & qubes-issues) ===")
for url in [
    "https://api.github.com/repos/QubesOS/qubes-vmm-xen/pulls?state=all&per_page=10&sort=updated&direction=desc",
    "https://api.github.com/repos/QubesOS/qubes-issues/issues?state=all&per_page=10&sort=created&direction=desc",
]:
    try:
        data = json.loads(fetch(url))
        print(f"--- {url} ---")
        for item in data[:8]:
            print(f"  #{item['number']} [{item['state']}] {item['created_at']} {item['title']}")
    except Exception as e:
        print(f"  GitHub API error for {url}: {e}")
