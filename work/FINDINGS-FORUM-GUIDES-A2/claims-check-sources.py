#!/usr/bin/env python3
import glob, os, re, sys
SRC = sys.argv[1]
PROOFS = sys.argv[2]
sources = [open(f, errors="replace").read() for f in glob.glob(f"{SRC}/*")]
folders = ["forum__18987__nvidia-driver-rpmfusion-dom0-install", "forum__20126__salt-sys-backup-firewall-xml",
           "forum__9515__cuda-stubdomain-patch-r41", "forum__guides__top10-dom0-xen-policy-checks"]
surviving = {}
for fo in folders:
    for p in glob.glob(f"{PROOFS}/{fo}/*"):
        if os.path.isfile(p) and not p.endswith("README.md"):
            surviving[os.path.relpath(p, PROOFS)] = open(p, errors="replace").read()
ALL = "\n".join(sources) + "\n" + "\n".join(surviving.values())
CLAIMS = [
 ("a74a5065", "sha256 of stand-in rpm"), (r"digests OK", "rpm -K"), (r"localpkg_gpgcheck = 0", "dnf5 localpkg_gpgcheck"), (r"pkg_gpgcheck = 0", "dnf5 pkg_gpgcheck"),
 (r"skipped OpenPGP checks for 1 package from repository: @commandline", "dnf5 warning line"), (r"scriptlet ran as uid 0 at 2026-12-13T16:32:57Z", "marker file line"),
 (r"\[u30-marker-1\.0-1 \]", "self-check output"), (r"Fedora 18", "Fedora 18"), (r"260\.19", "driver 260.19"),
 (r"18,367", "views 18987"), (r"16,687", "views 20126"), (r"13,349", "views 9515"), (r"49,733", "views 19000"), (r"30,272", "views 9991"), (r"20,927", "views 20265"),
 (r"17,818", "views 23356"), (r"13,435", "views 21532"), (r"12,858", "views 23380"), (r"12,690", "views 20984"),
 (r"exit=7", "curl refused"), (r"action=accept", "QubesDB accept"), (r"net\.py:7(67|79)", "net.py"), (r"firewall\.py:528", "firewall.py"), (r"admin\.py:18", "admin.py"),
 (r"SM5\.\.\.\.T\.\s+/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs", "rpm -V after patch"), (r"libxenlight failed to create new domain", "start failure"),
 (r"Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100", "panic line"), (r'name = "sys-net" .*\(n0,r1\)', "xenstore perms"),
 (r"Cannot connect to qrexec agent for 600 seconds", "qrexec timeout"), (r"16:47:47", "boot time"), (r"16:53:04", "kill time"),
 (r"38be433", "xen commit"), (r"4eba554", "stubdom commit"), (r"2024-01-09", "4321 closed"), (r"2023-12-27", "38be433 date"), (r"2024-01-21", "4eba554 date"),
 (r"3,?700", "3700 MB"), (r"4,?000", "4000 MB"), (r"Invalid device format: 01\.0", "resolver reject"), (r"rd\.qubes\.hide_pci=01\.0", "automation value"),
 (r'writeFiltering="no"', "permissive xml"), (r'nostrictreset="yes"', "no-strict-reset xml"), (r"1,?018 MiB", "tmpfs size"), (r"42 s", "sys-usb restart"),
 (r"code: 135|code 135", "sleep exit 135"), (r"Before=qubes-preload-dispvm\.service", "unit ordering"), (r"copytree\('/srv'", "qubessalt copytree"), (r"4\.3\.48", "agent networking"),
 (r"6\.18\.64-1", "kernel"), (r"4\.19\.6", "xen"), (r"4\.3\.53", "core-dom0"), (r"4\.3\.26", "core-dom0-linux"), (r"4\.3\.36", "admin-client"), (r"4\.3\.4\b", "stubdom"),
 (r"4\.3\.19", "salt vm"), (r"4\.3\.8", "salt qvm"), (r"4\.2\.4", "mgmt-salt"), (r"<public-ip>", "dnf5"), (r"4\.20\.1", "rpm"), (r"6 vCPU, 14 GiB", "lab size"),
 (r"qrexec_timeout 600|qrexec_timeout=600", "qrexec timeout setting"), (r"2026-09-25", "19000 edit"), (r"2026-04-24", "9991 edit"), (r"2024-12-09", "20265 edit"),
 (r"2023-08-15", "18987 edit"), (r"2026-08-18", "23356 edit"), (r"2026-04-25", "20126 edit"), (r"2026-07-22", "21532 edit"), (r"2023-09-12", "9515 edit"), (r"2026-07-02", "23380 edit"),
 (r"post 47", "smt=on declined"), (r"HTTP 404|returns 404", "404 link"),
]
bad = 0
for rx, what in CLAIMS:
    ok = re.search(rx, ALL)
    print(("OK      " if ok else "MISSING ") + what)
    bad += not ok
rep = surviving["forum__guides__top10-dom0-xen-policy-checks/grub.guide-replace.cfg"]
app = surviving["forum__guides__top10-dom0-xen-policy-checks/grub.guide-append.cfg"]
grub_ok = ("rd.luks.uuid" not in rep and "plymouth.ignore-serial-consoles" not in rep and "rd.qubes.hide_all_usb" in rep and "rd.luks.uuid" in app and "rd.qubes.hide_all_usb" in app)
print("grub files back the GRUB observation:", grub_ok)
print(f"{len(CLAIMS) - bad} OK, {bad} missing")
sys.exit(1 if bad or not grub_ok else 0)
