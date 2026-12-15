#!/usr/bin/env python3
"""Apply the CJ-TR2a edits to a freshly fetched issue body. usage: edit.py <n> [--apply]"""
import json, sys, urllib.request

TOKEN = open('/home/user/ghub').read().strip()
API = 'https://api.github.com/repos/QubesOS/qubes-issues/issues/'
SIG = 'Written with AI assistance.'

P48 = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dd2d48735d1ce20e02ae6be9efd1ed37b5059770/proofs/QubesOS__qubes-issues__11348/README.md'
P50 = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md'
P54 = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/README.md'
P56 = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1629f915500b7561a6b5d68c2b72567a628cf0f8/proofs/QubesOS__qubes-issues__11356/README.md'
RAW56 = 'https://github.com/faycalbaklouti/qubes-os-security-lab/raw/1629f915500b7561a6b5d68c2b72567a628cf0f8/proofs/QubesOS__qubes-issues__11356/screenshots/'

EDITS = {}

EDITS[11348] = [
    ("it is left behind as a halted `dispXXXX` qube on disk and in `qubes.xml` instead of being deleted.",
     "it is left behind as a halted `dispXXXX` qube in `qvm-ls` and `qubes.xml` instead of being deleted. "
     "(Corrected 12 Dec: this used to say \"on disk\". The leftover has no LVM volumes, only an empty "
     "`/var/lib/qubes/appvms/dispXXXX` directory.)"),
    ("is deleted from `app.domains`, disk, and `qubes.xml`,",
     "is deleted from `app.domains` and `qubes.xml`,"),
    ("until reboot (`cleanup-dispvms`) or manual `qvm-remove`.\n",
     "until reboot (`cleanup-dispvms`) or manual `qvm-remove`.\n\n"
     "Re-run on 12 Dec with the steps above on stock `qubes-core-dom0-4.3.53-1.fc41` (nested Qubes OS 4.3.2 lab, "
     "`fedora-44-xfce` instead of `fedora-41-xfce`). Two failed starts left two halted disposables with "
     "`auto_cleanup=True`; a third run shows what one of them keeps:\n\n"
     "```text\n"
     "qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp6512'\n"
     "qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp6765'\n"
     "$ qvm-ls --class DispVM  (only qubes based on e2e-tr2a-dvm-oom)\n"
     "disp6512|DispVM|Halted|e2e-tr2a-dvm-oom\n"
     "disp6765|DispVM|Halted|e2e-tr2a-dvm-oom\n"
     "# third run, leftover disp6271\n"
     "$ qvm-prefs disp6271 auto_cleanup\n"
     "True\n"
     "$ grep -c \"<property name=\\\"name\\\">disp6271</property>\" /var/lib/qubes/qubes.xml\n"
     "1\n"
     "$ lvs --noheadings -o lv_name,lv_size qubes_dom0 | grep disp6271\n"
     "(no LVs)\n"
     "$ ls -la /var/lib/qubes/appvms/disp6271\n"
     "total 8\n"
     "drwxr-sr-x  2 root qubes 4096 Dec 12 13:11 .\n"
     "drwxrws--- 29 root qubes 4096 Dec 12 13:11 ..\n"
     "```\n\n"
     "The `qrexec-client-vm` path was not re-run. Full logs and scripts: " + P48 + "\n"),
]

EDITS[11350] = [
    ("Existing installed templates keep their key until re-keyed (tested commands in first comment).\n",
     "Existing installed templates keep their key until re-keyed (tested commands in first comment).\n\n"
     "Re-checked on 12 Dec in the real template: `qubes-template-archlinux-4.3.0-202608190001` installed with "
     "`qvm-template` on Qubes OS 4.3.2. The issue's check finds the key on disk, and pacman installs a package from a "
     "test repository (`SigLevel = Required`) signed with the key copied out of the public RPM. After the first "
     "comment's re-key commands (without the final `pacman -Syu`, the template had no network) and a template "
     "restart, the key file is gone and the same repository is refused. An official Arch package signature still "
     "verifies.\n\n"
     "```text\n"
     "# template as published\n"
     "$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls\n"
     "   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key\n"
     "$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test\n"
     "installing tr2a-leaked-key-test...\n"
     "rc=0\n"
     "# after the re-key commands and a restart\n"
     "$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls\n"
     "$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test\n"
     "error: database 'tr2a' is not valid (invalid or corrupted database (PGP signature))\n"
     "rc=1\n"
     "```\n\n"
     "Full run, versions and scripts: " + P50 + "\n"),
]

EDITS[11354] = [
    ("I reproduced this in a nested Xen (QEMU/KVM, minimal PV dom0, a small probe calling the hypercalls directly), "
     "built from the signed 4.19.6 tarball with all release4.3 patches. Lock-free domctls still worked; locked ones "
     "did not return within 20 s. An explicit domain ID gave the same hang after `-EINVAL`. With the patch below, "
     "both cases return the error and the next locked domctl completes.\n",
     "I reproduced this in a nested Xen (QEMU/KVM, minimal PV dom0, a small probe calling the hypercalls directly), "
     "with the hypervisor Qubes ships (`/boot/xen-4.19.6.gz` from `xen-hypervisor-4.19.6-7.fc41`) and with a source "
     "build of the same release4.3 tree. Lock-free domctls still worked; locked ones did not return within 20 s. An "
     "explicit domain ID gave the same hang after `-EINVAL`. With the patch below, both cases return the error and "
     "the next locked domctl completes:\n\n"
     "```text\n"
     "# shipped xen-hypervisor-4.19.6-7\n"
     "[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22\n"
     "[probe] after explicit-domid create: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0\n"
     "[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked\n"
     "(XEN) domctl: out of available domid values, reboot the system\n"
     "[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)\n"
     "[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked\n"
     "# 4.19.6-7 + QubesOS/qubes-vmm-xen#226\n"
     "[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22\n"
     "[probe] after explicit-domid create: locked XEN_DOMCTL_createdomain -> 0 (d1)\n"
     "[probe] after explicit-domid create: RESULT domctl lock free (locked domctl completed)\n"
     "[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)\n"
     "[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)\n"
     "```\n\n"
     "The domctls come from the probe, not from libxl, and no Qubes system was booted with the patched hypervisor. "
     "Commands, full logs, probe source and binary hashes (12 Dec run): " + P54 + "\n"),
]

STOCK_BEFORE = RAW56 + 'stock-4.3.20-1-before.png'
STOCK_AFTER = RAW56 + 'stock-4.3.20-2-after.png'

EDITS[11356] = [
    ("so I do not know which window managers hit this in practice.\n",
     "so I do not know which window managers hit this in practice.\n\n"
     "On 12 Dec the two commands above also ran on the real dom0 screen of Qubes OS 4.3.2 (xfwm4 4.18), with one "
     "`xterm` from a test qube open. The shipped `qubes-guid` 4.3.20 exited with status 1 and the window "
     "disappeared. The `qubes-guid` from the #196 package logged the \"window manager bug?\" message and kept the "
     "window. The other qubes' `qubes-guid` were paused while the properties were wrong, so only the test qube's "
     "saw them.\n\n"
     "```text\n"
     "-- guid stderr (stock-4.3.20):\n"
     "Icon size: 128x128\n"
     "ErrorHandler: BadValue (integer parameter out of range for operation)\n"
     "                 Major opcode: 20 (X_GetProperty)\n"
     "                 Minor opcode: 0\n"
     "                 Value:        0x8\n"
     "                 Failed serial number:  1018\n"
     "                 Current serial number: 1018\n"
     "qubes-guid exit status: 1\n"
     "-- guid stderr (pr196-bd2b839):\n"
     "Icon size: 128x128\n"
     "Invalid _NET_WORKAREA property (window manager bug?):\n"
     "   act_fmt 32 (expected 32)\n"
     "   nitems 4 (expected 12)\n"
     "   act_type 6 (expected 6)\n"
     "Using old values:\n"
     "      x: 0\n"
     "      y: 0\n"
     "  width: 1024\n"
     " height: 768\n"
     "```\n\n"
     "Whole dom0 screen with 4.3.20, before the commands and after them. The second capture was taken after the "
     "properties were restored, so the panel looks normal; the remaining KeePassXC window belongs to another test "
     "qube.\n\n"
     "| Before | After (test window gone) |\n"
     "|---|---|\n"
     "| ![dom0 screen before the xprop commands, qubes-guid 4.3.20: the test qube's xterm is shown](" + STOCK_BEFORE + ") "
     "| ![dom0 screen after the xprop commands, qubes-guid 4.3.20: the test qube's xterm is gone](" + STOCK_AFTER + ") |\n"),
]


def fetch(n):
    req = urllib.request.Request(API + str(n), headers={'Authorization': 'token ' + TOKEN})
    return json.load(urllib.request.urlopen(req))


def build(n, body):
    for old, new in EDITS[n]:
        if body.count(old) != 1:
            sys.exit(f'{n}: anchor not found exactly once: {old[:80]!r}')
        body = body.replace(old, new)
    if n == 11356:
        start = body.index('The same case also ran in dom0 of Qubes OS 4.3.2 on a separate Xvnc display')
        end_marker = 'traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt\n'
        end = body.index(end_marker) + len(end_marker)
        body = body[:start] + (
            "Full log of the 12 Dec run (commands, versions, both binaries' stderr, all four screen captures): " + P56 + "\n\n"
            "An earlier run on a separate Xvnc display in dom0 (stock 4.3.18 and 4.3.20, an older version of the fix) had "
            "the same result: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt\n"
        ) + body[end:]
    heads = ['### Qubes OS release', '### Brief summary', '### Steps to reproduce', '### Expected behavior',
             '### Actual behavior', '### Additional information']
    pos = [body.index(h) for h in heads]
    assert pos == sorted(pos), 'headings out of order'
    assert body.rstrip().endswith(SIG), 'signature not last'
    assert body.count('<details>') == body.count('</details>')
    assert body.count('```') % 2 == 0
    assert len(body) < 65000
    return body


if __name__ == '__main__':
    n = int(sys.argv[1])
    live = fetch(n)
    new = build(n, live['body'])
    open(f'/tmp/opencode/cj-tr2a/{n}.new.md', 'w').write(new)
    print(n, 'old', len(live['body']), 'new', len(new), 'updated_at', live['updated_at'])
    if '--apply' in sys.argv:
        req = urllib.request.Request(API + str(n), method='PATCH',
                                     data=json.dumps({'body': new}).encode(),
                                     headers={'Authorization': 'token ' + TOKEN, 'Content-Type': 'application/json'})
        r = json.load(urllib.request.urlopen(req))
        print('patched', r['updated_at'], r['body'] == new)
