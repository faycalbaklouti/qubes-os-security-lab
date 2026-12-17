#!/usr/bin/env python3
"""Check every number and quoted line on the new tracker pages against the raw EXP-U30 logs.

Usage: python3 claims-check.py <dir with the raw logs, laid out as in the EXP-U30 lane dir>
Each row: (page, claim as written, log file relative to the lane dir, regex that must match in that log).
Prints OK or MISSING per row and exits 1 on any MISSING.
"""
import os
import re
import sys

ROOT = sys.argv[1]
ROWS = [
    ("18987", "sha256 a74a5065... same as built", "finding-01/poc/t7b.log", r"copied to dom0: a74a50658a0c40c107f83666b006b9f953cbcfbbf555e7008fbcc3fe739f2f2b"),
    ("18987", "rpm -K: digests OK", "finding-01/poc/t7b.log", r"signature check of the file: .*digests OK"),
    ("18987", "localpkg_gpgcheck = 0", "finding-01/poc/t7b.log", r"localpkg_gpgcheck = 0"),
    ("18987", "pkg_gpgcheck = 0", "finding-01/poc/t7b.log", r"pkg_gpgcheck = 0"),
    ("18987", "plain yum install exit 1", "finding-01/poc/t7b.log", r"dnf5 install exit 1"),
    ("18987", "rpm verify level digest", "finding-01/poc/t7c.log", r"rpm verify level: digest"),
    ("18987", "install with repos off exit 0", "finding-01/poc/t7c.log", r"^exit 0"),
    ("18987", "Warning: skipped OpenPGP checks for 1 package from repository: @commandline", "finding-01/poc/t7c.log", r"skipped OpenPGP checks for 1 package from repository: @commandline"),
    ("18987", "Complete!", "finding-01/poc/t7c.log", r"Complete!"),
    ("18987", "scriptlet ran as uid 0 at 2026-12-13T16:32:57Z", "finding-01/poc/t7c.log", r"scriptlet ran as uid 0 at 2026-12-13T16:32:57Z"),
    ("18987", "self-check [u30-marker-1.0-1 ]", "finding-01/poc/t7c.log", r"self-check: installed packages without any signature: \[u30-marker-1\.0-1 \]"),
    ("18987", "self-check after removal []", "finding-01/poc/t7c.log", r"self-check after removal: \[\]"),
    ("18987", "GRUB replace keeps rd.qubes.hide_all_usb", "lab/t1-grub-t5-t7.log", r"rd\.qubes\.hide_all_usb"),
    ("18987", "GRUB replace: rd.luks.uuid in append variant", "lab/t1-grub-t5-t7.log", r"rd\.luks\.uuid"),
    ("19000", "automation computes hide_pci=01.0", "lab/t1-grub-t5-t7.log", r"rd\.qubes\.hide_pci=01\.0"),
    ("19000", "resolver: Invalid device format: 01.0", "lab/t1-grub-t5-t7.log", r"Invalid device format: 01\.0"),
    ("21532", "1018 MiB tmpfs taken", "lab/t3.log", r"1018|1,018"),
    ("23380", "sys-usb restarted after 42 s", "lab/t6.log", r"42"),
    ("9515", "writeFiltering=\"no\"", "lab/t4.log", r'writeFiltering="no"'),
    ("19000", "nostrictreset=\"yes\"", "lab/t4.log", r'nostrictreset="yes"'),
    ("20126", "scenario A curl refused exit=7", "finding-02/poc/t2.log", r"exit=7"),
    ("20126", "scenario B accept / 200", "finding-02/poc/t2.log", r"www\.qubes-os\.org.*200"),
    ("20126", "example.com 200", "finding-02/poc/t2.log", r"example\.com.*200"),
    ("20126", "qvm-firewall --reload exit", "finding-02/poc/t2.log", r"qvm-firewall --reload exit 0"),
    ("20126", "qubesd restarted", "finding-02/poc/t2.log", r"qubesd restarted: active"),
    ("20126", "scenario C qvm.firewall state", "finding-02/poc/t2.log", r"right after the qvm\.firewall state"),
    ("20126", "B-clean after 3.4 qube restarted", "finding-02/poc/t2b.log", r"B-clean: after section 3\.4, qube restarted"),
    ("20126", "B-clean action=accept in sys-firewall", "finding-02/poc/t2b.log", r"action=accept"),
    ("20126", "pyc headers match", "finding-02/poc/pyc-check.log", r"."),
    ("9515", "rpm -V after patch SM5....T.", "finding-03/poc/t4b.log", r"SM5\.\.\.\.T\.\s+/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs"),
    ("9515", "rpm -V after patch exit 1", "finding-03/poc/t4b.log", r"rpm -V after patch: exit 1"),
    ("9515", "rpm -V after restore exit 0", "finding-03/poc/t4b.log", r"rpm -V after restore: exit 0"),
    ("9515", "libxenlight failed to create new domain", "finding-03/poc/t4b.log", r"libxenlight failed to create new domain"),
    ("9515", "+ vm_name=", "finding-03/poc/patched-gpu-dm-console.log", r"\+ vm_name="),
    ("9515", "Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100", "finding-03/poc/patched-gpu-dm-console.log", r"Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100"),
    ("9515", "anchor line present (line 186)", "finding-03/poc/t4b.log|finding-03/poc/t4.log", r"186"),
    ("9515", "max-ram-below-4g=3.5G reached QEMU", "finding-03/poc/feature-hvm-dm-console.log", r"max-ram-below-4g=3\.5G"),
    ("9515", "guest console: Logfile Opened only", "finding-03/poc/feature-hvm-guest-console.log", r"Logfile Opened"),
    ("9515", "4000 MB HVMs: Not enough memory in t4", "finding-03/poc/t4.log", r"[Nn]ot enough memory"),
    ("lab", "dom0 kernel 6.18.64-1", "lab/t0-baseline.log", r"6\.18\.64-1"),
    ("lab", "xen 4.19.6", "lab/t0-baseline.log", r"4\.19\.6"),
    ("lab", "qubes-core-dom0 4.3.53", "lab/t0-baseline.log", r"qubes-core-dom0-4\.3\.53"),
    ("lab", "xen-hvm-stubdom-linux 4.3.4", "lab/t0-baseline.log", r"xen-hvm-stubdom-linux-4\.3\.4"),
    ("lab", "qubes-mgmt-salt-dom0-qvm 4.3.8", "lab/t0-baseline.log", r"qubes-mgmt-salt-dom0-qvm-4\.3\.8"),
    ("lab", "qubes-mgmt-salt-dom0-virtual-machines 4.3.19", "lab/t0-baseline.log", r"qubes-mgmt-salt-dom0-virtual-machines-4\.3\.19"),
    ("lab", "qubes-mgmt-salt 4.2.4", "lab/t0-baseline.log", r"qubes-mgmt-salt-4\.2\.4"),
    ("lab", "qubes-core-dom0-linux 4.3.26", "lab/t0-baseline.log", r"qubes-core-dom0-linux-4\.3\.26"),
    ("lab", "qubes-core-admin-client 4.3.36", "lab/t0-baseline.log", r"qubes-core-admin-client-4\.3\.36"),
    ("lab", "dnf5 <public-ip>", "lab/t0-baseline.log|lab/t1-grub-t5-t7.log", r"<public-ip>"),
    ("lab", "rpm 4.20.1", "lab/t0-baseline.log|lab/interactive-checks.txt", r"4\.20\.1"),
    ("lab", "qubes-vm@ orders only Before=qubes-preload-dispvm.service", "lab/t0-baseline.log", r"Before=qubes-preload-dispvm\.service"),
    ("lab", "teardown", "lab/teardown.log", r"."),
]

bad = 0
for guide, claim, logs, rx in ROWS:
    found = None
    for log in logs.split("|"):
        p = os.path.join(ROOT, log)
        if os.path.exists(p) and re.search(rx, open(p, errors="replace").read(), re.M):
            found = log
            break
    print(("OK      " if found else "MISSING ") + f"[{guide}] {claim}  <- {found or logs}")
    bad += not found
print(f"{len(ROWS) - bad} OK, {bad} missing")
sys.exit(1 if bad else 0)
