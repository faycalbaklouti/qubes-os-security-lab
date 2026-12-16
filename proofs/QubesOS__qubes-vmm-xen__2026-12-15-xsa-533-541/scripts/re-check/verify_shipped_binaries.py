#!/usr/bin/env python3
import datetime
import gzip
import hashlib
import os
import re
import subprocess
import urllib.request
import xml.etree.ElementTree as ET

W = "./work"
RPM_DIR = f"{W}/rpms"
os.makedirs(RPM_DIR, exist_ok=True)

print("TIMESTAMP_UTC:", datetime.datetime.now(datetime.timezone.utc).isoformat())
print("HOST:", os.uname().nodename, "BOOT_ID:", open("/proc/sys/kernel/random/boot_id").read().strip())

def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "qubes-audit-ver/1.0"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()

def find_rpm_url(repo_base, pkg_name, want_ver_rel):
    repomd = fetch(f"{repo_base}/repodata/repomd.xml")
    root = ET.fromstring(repomd)
    ns = {"r": "http://linux.duke.edu/metadata/repo"}
    prim_href = None
    for d in root.findall("r:data", ns):
        if d.attrib.get("type") == "primary":
            prim_href = d.find("r:location", ns).attrib["href"]
    pdata = fetch(f"{repo_base}/{prim_href}")
    if prim_href.endswith(".zst"):
        pxml = subprocess.check_output(["zstd", "-dc"], input=pdata)
    elif prim_href.endswith(".gz"):
        pxml = gzip.decompress(pdata)
    else:
        pxml = pdata
    proot = ET.fromstring(pxml)
    cns = {"c": "http://linux.duke.edu/metadata/common"}
    for pkg in proot.findall("c:package", cns):
        if pkg.find("c:name", cns).text == pkg_name:
            v = pkg.find("c:version", cns)
            vr = f"{v.attrib['ver']}-{v.attrib['rel']}"
            if vr == want_ver_rel:
                href = pkg.find("c:location", cns).attrib["href"]
                cs = pkg.find("c:checksum", cns).text
                return f"{repo_base}/{href}", cs
    return None, None

targets = [
    ("r43-sec", "https://yum.qubes-os.org/r4.3/security-testing/dom0/fc41", "xen-hypervisor", "4.19.6-7.fc41"),
    ("r43-cur", "https://yum.qubes-os.org/r4.3/current/dom0/fc41", "xen-hypervisor", "4.19.6-5.fc41"),
    ("r44-dev", "https://yum.qubes-os.org/rdevel/current-testing/host/fc41", "xen-hypervisor", "4.22.0-1.18.fc41"),
    ("r43-libvirt", "https://yum.qubes-os.org/r4.3/current/dom0/fc41", "libvirt-daemon-driver-libxl", "10.5.0-3.fc41"),
    ("r44-libvirt", "https://yum.qubes-os.org/rdevel/current-testing/host/fc41", "libvirt-daemon-driver-libxl", "12.8.0-2.6.fc41"),
]

def run(cmd, cwd=None):
    p = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return p.returncode, p.stdout

for tag, base, name, vr in targets:
    url, expected_sha = find_rpm_url(base, name, vr)
    print(f"\n=== RPM {tag}: {name}-{vr} ===")
    if not url:
        print("  NOT FOUND in repodata")
        continue
    rpm_path = f"{RPM_DIR}/{tag}-{name}-{vr}.rpm"
    if not os.path.exists(rpm_path):
        data = fetch(url)
        open(rpm_path, "wb").write(data)
    actual_sha = hashlib.sha256(open(rpm_path, "rb").read()).hexdigest()
    print(f"  url={url}")
    print(f"  sha256={actual_sha} match={actual_sha == expected_sha}")
    edir = f"{RPM_DIR}/ext-{tag}"
    os.makedirs(edir, exist_ok=True)
    run(["bash", "-c", f"rpm2cpio {rpm_path} | cpio -idmu --quiet"], cwd=edir)
    _, flist = run(["find", ".", "-type", "f"], cwd=edir)
    print("  files:", sorted(flist.splitlines()))

    if name == "xen-hypervisor":
        for root_d, _, files in os.walk(edir):
            for fn in sorted(files):
                fp = os.path.join(root_d, fn)
                if fn.endswith(".config"):
                    txt = open(fp).read()
                    hits = [l for l in txt.splitlines() if re.search(r"CONFIG_BIGMEM|CONFIG_DEBUG=|CONFIG_DEBUG_INFO|CONFIG_GRANT_TABLE|CONFIG_X86", l)]
                    print(f"  [{fn}]: " + " | ".join(hits[:10]))
                if fn.endswith(".gz") and "xen-" in fn:
                    raw = gzip.decompress(open(fp, "rb").read())
                    elf = f"{edir}/xen-decompressed.elf"
                    open(elf, "wb").write(raw)
                    _, bid = run(["readelf", "-n", elf])
                    for line in bid.splitlines():
                        if "Build ID" in line:
                            print(f"  [{fn}] {line.strip()}")
                    _, syms = run(["nm", elf])
                    print(f"  [{fn}] nm lines={len(syms.splitlines())}")
                if "xen-syms" in fn or fn.endswith(".efi"):
                    _, bid = run(["readelf", "-n", fp])
                    for line in bid.splitlines():
                        if "Build ID" in line:
                            print(f"  [{fn}] {line.strip()}")
        syms_files = [os.path.join(r, fn) for r, _, fs in os.walk(edir) for fn in fs if "xen-syms" in fn]
        if syms_files:
            sf = syms_files[0]
            print(f"  --- Disassembling shipped symbols in {os.path.basename(sf)} ---")
            for sym in ["xenmem_add_to_physmap", "p2m_pt_set_entry", "paravirt_ctxt_switch_to", "gnttab_unpopulate_status_frames"]:
                _, d = run(["objdump", "-d", f"--disassemble={sym}", sf])
                calls = [l.strip() for l in d.splitlines() if "call" in l]
                print(f"  [{sym}] lines={len(d.splitlines())} calls={calls[:15]}")
                if sym == "p2m_pt_set_entry":
                    print("    first 35 insns:")
                    for l in d.splitlines()[:45]:
                        if l.strip():
                            print("     ", l)
            _, nm_out = run(["nm", "-S", sf])
            for line in nm_out.splitlines():
                if any(k in line for k in ["opt_gnttab_max_version", "perdom_l3t", "iommu_iotlb_flush_all", "iommu_iotlb_flush"]):
                    print("  sym:", line)
            m = re.search(r"^([0-9a-f]+)\s+([0-9a-f]+)\s+\S\s+opt_gnttab_max_version$", nm_out, re.M)
            if m:
                vaddr = int(m.group(1), 16)
                _, sec = run(["objdump", "-s", f"--start-address={hex(vaddr)}", f"--stop-address={hex(vaddr+4)}", sf])
                print("  opt_gnttab_max_version raw bytes:\n" + sec.strip())

    if name == "libvirt-daemon-driver-libxl":
        sos = [os.path.join(r, fn) for r, _, fs in os.walk(edir) for fn in fs if fn.endswith(".so")]
        for so in sos:
            _, st = run(["strings", so])
            hits = [l for l in st.splitlines() if re.search(r"genid|9pfs|p9|grant_version", l, re.I)]
            print(f"  [{os.path.basename(so)}] strings matching genid/9pfs/p9/grant_version ({len(hits)}):")
            for h in hits[:20]:
                print("   ", h)
            _, nm_u = run(["nm", "-D", "-u", so])
            u_hits = [l for l in nm_u.splitlines() if re.search(r"genid|9p|p9|grant", l, re.I)]
            print(f"  [{os.path.basename(so)}] undefined libxl syms matching genid/9p/p9/grant:", u_hits)
