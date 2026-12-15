import json, re

# (kind, prio, reason). Items with a "[low priority]" title tag and no entry here default to bug:low.
D = {}
def s(keys, kind, prio, reason):
    for k in keys.split():
        D[k] = (kind, prio, reason)

QI = "QubesOS/qubes-issues#"

# --- sec: demonstrated security impact under the project's threat model ---
s(QI+"11325", "sec", "high", "Tracker folder 01 HIGH: stubdomain keeps a freed host page mapped R/W, shown live (Trace 23/33).")
s(QI+"11318 QubesOS/qubes-core-admin#1000", "sec", "high", "Tracker folder 01 HIGH: named disposable loses its firewall after qubesd restart, live leak on default install.")
s(QI+"11368 QubesOS/qubes-gui-daemon#198", "sec", "high", "Tracker folder 01 HIGH: detached qube keeps recording the mic, shown on bare metal.")
s(QI+"11351 QubesOS/qubes-gui-daemon#193", "sec", "high", "Tracker folder 01 (08-MEDIUM), live on dom0 :0; maintainers labelled it P: major, so high matches their label.")
s(QI+"11319 QubesOS/qubes-core-admin#999", "sec", "mid", "Tracker folder 01 MEDIUM: expired allow rule stays enforced after qubesd restart, shown live.")
s(QI+"11321 QubesOS/qubes-core-agent-linux#704", "sec", "mid", "Tracker folder 01 MEDIUM: tightened firewall leaves established flows open, shown live.")
s(QI+"11366 QubesOS/qubes-app-linux-split-gpg2#43", "sec", "mid", "Live over real qrexec (Trace 56): client gets signatures from an [S] subkey without the sign prompt; QSB-084/124 class. Opt-in config with RSA keys, so mid.")
s(QI+"11398", "sec", "low", "Shown live on bare metal: client A made client B see TRUST_ULTIMATE for A's chosen key (same class as QSB-084). Low: needs a non-default qubes.Gpg policy and the key already in the vault keyring (advisory 07, folder 02). Minor template fits.")
s("mirage/qubes-mirage-firewall#238 mirage/qubes-mirage-firewall#242", "sec", "mid", "Firewall rule `specialtarget=dns proto=udp` accepts all UDP; live booted unikernel tcpdump proof (Trace 51). Needs a hand-written rule, so mid.")
s("Gizooyx/qubes-os-helper#1 Gizooyx/qubes-os-helper#2", "sec", "high", "Tracker advisory 64 HIGH: compromised qube writes ~/.bashrc or root Salt grains in dom0 through the tool's main function (real core.py, real GNU tar).")
s("BawdyAnarchist/quBSD#13 BawdyAnarchist/quBSD#14", "sec", "high", "Tracker advisory 62 HIGH: jail root reaches host-root eval; stock test shows host root exec. That is quBSD's main boundary.")
s("linuxboot/heads#2280", "sec", "high", "Tracker advisory 59 HIGH: boot media runs root commands in Heads before flash lock; 9-10/12 cases fail on real Heads scripts and BusyBox.")
s("unman/shaker#36", "sec", "mid", "Shown live on bare metal: a qube allowed only qubes.Git+public cloned and force-pushed `secret`; crosses dom0 policy. Community formula, so mid.")
s("Rudd-O/qubes-shared-folders#29", "sec", "mid", "Shown live on bare metal: client gets a folder outside its grant, no prompt. Needs an existing symlink in the share, so mid.")

# --- bug: high ---
s(QI+"11350 QubesOS/qubes-builder-archlinux#83 QubesOS/qubes-core-agent-linux#712", "bug", "high", "Published Arch template ships the pacman master secret key; maintainers labelled it P: major. Not `sec`: marmarek said community templates are outside security support.")

# --- bug: mid ---
mid = {
 QI+"11391 QubesOS/qubes-builderv2#273": "ISO builder accepts unsigned template RPMs (real make target). Build supply chain, installed systems not affected (advisory 63 MEDIUM, folder 02).",
 QI+"11392 QubesOS/qvm-create-windows-qube#102": "install.sh checks the 2019 root commit, not HEAD, before copying into dom0. Needs repo write access; advisory 63 MEDIUM hardening.",
 QI+"11386 QubesOS/qubes-builder-gentoo#15": "Unsigned lines appended to the clearsigned DIGESTS are trusted; build-time supply chain, folder 02.",
 QI+"11383 QubesOS/qubes-core-admin-client#545": "Truncated restore exits 0 and looks clean; scrypt pre-auth work unbounded. Reliability (advisory 61).",
 QI+"11382 QubesOS/qubes-antievilmaid#49": "AEM label `aem/../..` makes dom0 seal/unseal work outside its dirs. Needs access to the stick; container simulation only (advisory 61 MEDIUM).",
 QI+"11379 QubesOS/qubes-app-linux-usb-proxy#65": "Regression on main breaks qvm-usb detach once released; caught before release.",
 QI+"11378 QubesOS/qubes-core-qrexec#262": "A qube allowed to call policy.RegisterArgument can write a line that breaks every qrexec call. Needs that permission.",
 QI+"11376 QubesOS/qubes-core-agent-linux#711": "Open DNS flows keep reaching the old resolver after a DNS change; live verified (Trace 66). Folder 02.",
 QI+"11375 QubesOS/qubes-core-agent-linux#710": "IPv6-off qubes load the IPv6 accept-forward ruleset; live verified (Trace 66). Hardening, folder 02.",
 QI+"11373 QubesOS/qubes-core-admin#1016 QubesOS/qubes-core-admin-linux#253": "Compromised clock qube can exhaust dom0's grant pool so qubes can't start. Availability only (advisory 61 MEDIUM).",
 QI+"11372 QubesOS/qubes-core-admin#1015": "Waiting preloaded disposables keep the old firewall/tags; heals once used (folder 02 MEDIUM).",
 QI+"11371 QubesOS/qubes-core-admin#1014": "Disposables get the default guivm/audiovm tags instead of the template's, granting the wrong GUI/audio qube rights. Only setups with non-default guivm/audiovm.",
 QI+"11363 QubesOS/qubes-core-agent-windows#20": "qubes.OpenURL can start local programs in a Windows qube. Opt-in QWT, Wine-verified, not run in a Windows qube, so not `sec`.",
 QI+"11364 QubesOS/qubes-core-agent-windows#21": "qubes.OpenInVM executes .exe/.bat from the caller. Opt-in QWT, not run in a Windows qube; maintainer discussion on design.",
 QI+"11359 QubesOS/qubes-core-admin-linux#251": "Repeated rd.qubes.hide_pci= silently leaves earlier devices bound to dom0 drivers.",
 QI+"11358 QubesOS/qubes-core-admin-client#543": "Paranoid restore can leave restore-only admin rights on a qube restored from an untrusted backup (folder 02 MEDIUM).",
 QI+"11354 QubesOS/qubes-vmm-xen#226": "On R4.3, running out of domids leaks the domctl lock and hangs the toolstack until reboot.",
 QI+"11320 QubesOS/qubes-core-agent-linux#705": "Unsolicited forwarding from the uplink into non-vif interfaces (VPN ProxyVMs, two NICs in sys-net); HW42 confirmed the behavior. Hardening.",
 QI+"11396 QubesOS/qubes-app-linux-split-ssh#3": "Fedora vaults load keys without the user's -c/-t/-h restrictions (live). Not in a tracker advisory, so not `sec`.",
 "QubesOS/qubes-gui-daemon#200": "A qube can abort or grow (+1 GiB) its dom0 pacat-simple-vchan with command floods. Availability.",
 "QubesOS/qubes-gui-daemon#190": "Pasting a large clipboard image (allowed by protocol 1.9) kills qubes-guid.",
 "QubesOS/qubes-manager#484": "dom0 'copy to clipboard' leaves stale image metadata, so an older image from another qube is pasted under dom0's name.",
 "QubesOS/qubes-desktop-linux-manager#365": "Same stale-metadata clipboard bug as qubes-manager#484, in Global Config and Qube Updater.",
 "QubesOS/qubes-vmm-xen#224": "libxenvchan crashes its caller instead of returning NULL when init fails (e.g. gntalloc limit).",
 "QubesOS/qubes-gui-agent-windows#15": "Windows GUI agent reads past grant_refs after a resolution change outside SetVideoMode(); normal-use path.",
 "QubesOS/qubes-core-admin-addon-whonix#32": "Whonix qubes can read dom0's timezone from QubesDB; enables the existing anon-timezone feature. Privacy fix, no attack shown.",
 "QubesOS/rust-vmm#1 rust-vmm/rust-vmm#221": "Safe vm-memory API does UB/segfaults on lazy Xen grant regions (Miri, live Xen domains). Memory safety, no Qubes consumer shown affected (advisory 62 MEDIUM).",
 "Whonix/Whonix-Installer#4 Whonix/Whonix-Installer#5": "Elevated Windows installer runs the first VBoxManage.exe found on C:\\. Windows hosts only, not run on Windows (advisory 65 MEDIUM).",
 "Whonix/onion-grater#15 Whonix/onion-grater#16": "With opt-in profiles a workstation can list/delete other workstations' onions. Mocked/container Tor only; folder 02 MEDIUM, opt-in.",
 "mirage/qubes-mirage-firewall#239": "In the documented OpenBSD-NetVM setup, dsthost= rules don't resolve and drop rules fail open. Uncommon topology.",
 "robur-coop/qubes-miragevpn#24 robur-coop/qubes-miragevpn#25": "Fragmented UDP replies through the tunnel never reach the client. Functional.",
 "palainp/qubes-mirage-dnshole#12 palainp/qubes-mirage-dnshole#13": "Client can spoof another client's source IP and skip the blocklist; shim harness only (MEDIUM).",
 "Rudd-O/ansible-qubes#22 Rudd-O/ansible-qubes#23": "Managed qube can make the control qube read without bound (memory exhaustion) and exception decoding always crashes.",
 "ben-grande/qusal#147 ben-grande/qusal#148": "sys-wireguard without DNS= drops all client connections (live); Endpoint widening is hardening only (advisory 62 corrected to LOW).",
 "mirage/shared-memory-ring#45 mirage/shared-memory-ring#46": "A ring peer can make a Mirage unikernel loop until out of memory. Availability.",
 "James333666999/qubes-core-wg#1 James333666999/qubes-core-wg#2": "Config DNS= injects nft rules (cleartext packets in netns lab), and no conntrack flush on server switch. Community gateway.",
 "reynir/qubes-mirage-ssh-agent#19 reynir/qubes-mirage-ssh-agent#20": "Agent rejects every call on Qubes 4.1+; security claim refuted, functional only.",
 "unman/shaker#38": "git clone/pull/push via sys-git hangs on every Fedora client (bash /bin/sh); Debian clients work.",
 "unman/shaker#37": "qubes-builder/qubes-doc states fail: bundled gh signing key expired.",
 "v4l2loopback/v4l2loopback#685": "Writer can trigger `kernel BUG at mm/usercopy.c` that kills the reader on hardened-usercopy kernels (shown in a VM).",
 "QubesOS/qubes-app-yubikey#25": "Fail-open on a misconfiguration: shipped comment-only or mistyped key file lets dom0 login through without the token (5 logins on real hardware). Only dom0 root writes the file, so `bug`, not `sec`; but a silent login-factor bypass is more than low.",
 "codewhitesec/qubes-keepass#14": "Tool does nothing on Xfce, the default Qubes desktop (live). Kept mid.",
 "QubesOS/qubes-core-admin#997 QubesOS/qubes-core-agent-linux#703": None,
}
for k, r in mid.items():
    if r: s(k, "bug", "mid", r)

s("QubesOS/qubes-core-admin#997 QubesOS/qubes-core-agent-linux#703", "feat", "mid", "New qubes.ConnectUDP service (implements feature request #11335) and its default-deny policy.")
s(QI+"11369", "feat", "mid", "Issue type Feature: evaluate default Xen side-channel mitigations.")

# --- bug: low (no existing tag) ---
low = {
 QI+"11365 QubesOS/qubes-core-admin#1011": "Needs a manually set IP, a clone and both running; clones start with the same rules, and marmarek says copying the IP is intended.",
 QI+"11362 QubesOS/qubes-core-agent-windows#19 QubesOS/qubes-windows-utils#11": "Local Windows user to SYSTEM inside one qube; intra-qube privilege is not a Qubes boundary (advisory 40).",
 QI+"11384 QubesOS/qubes-desktop-linux-manager#366": "USB device names shown as Pango markup: cosmetic spoofing of the device's own entry (advisory 61).",
 QI+"11356 QubesOS/qubes-gui-daemon#196": "Only a dom0 program can trigger the qubes-guid exit; no qube can cause it.",
 QI+"11355 QubesOS/qubes-notification-proxy#24": "Agent exits and loses pending notifications; systemd restarts it after 1 s.",
 QI+"11348 QubesOS/qubes-core-admin#1005": "Failed disposable starts leave halted dispXXXX entries to clean up by hand; no volumes left.",
 QI+"11331 QubesOS/qubes-core-qrexec#256": "Needs all 256 pending-ask slots in use or a killed policy handler; tracker advisory 16 LOW.",
 QI+"11330 QubesOS/qubes-gui-daemon#191": "-p cardinal parsing overflow is reached only from dom0's own command line.",
 "QubesOS/qubes-desktop-linux-manager#363": "marmarek put it in the low-priority review queue: hardening, no real user hit.",
 "QubesOS/qubes-core-admin#1018": "Docstring table restore, docs only.",
 "QubesOS/qubes-core-admin#1010": "Consistency fix: only a qube allowed to set its own tag-created-vm-with feature.",
 "QubesOS/qubes-desktop-linux-common#84": "App icon path traversal writes a recoloured PNG; tracker advisory 21 LOW.",
 "QubesOS/qubes-core-admin-client#544": "Audio-only daemon probes +gui and spams policy denials; opt-in sys-audio.",
 "QubesOS/qubes-core-admin-client#542": "CI-only pylint 4.2 fix.",
 "QubesOS/qubes-gui-daemon#195": "SELinux module install error message on every dom0 update; no functional effect shown.",
 "QubesOS/qubes-core-qubesdb#88": "Root in a qube can grow its dom0 qubesdb-daemon memory (DoS); tracker advisory 06 LOW.",
 "QubesOS/qubes-core-qrexec#257": "Second large-buffer call fails in qubes without the GUI agent; fallback only.",
 "QubesOS/qubes-gui-agent-windows#16": "Keycode bounds check; GUI daemon is trusted, defence in depth.",
 "QubesOS/qubes-issues#11387 QubesOS/qubes-gentoo#41": "Rollback to an older signed tag only, no code injection (advisory 62); plus a packaging fix.",
 "arkenoi/qubes-win-idd-driver#10 arkenoi/qubes-win-idd-driver#11": "Developer testbed scripts only, not in the user RPM (advisory 64).",
 "nil0x42/qubes-screenshooter#4": "Unstripped screenshot sent only when the README's prerequisites are missing; tracker LOW. Kept low.",
}
for k, r in low.items():
    s(k, "bug", "low", r)

# --- perf ---
s("QubesOS/qubes-core-qrexec#259", "perf", "mid", "Idle qrexec-agent wakes every second in every running qube.")
s("QubesOS/qubes-core-admin-client#540", "perf", "mid", "Every template install compresses and decompresses ~6 GB for nothing.")
s("QubesOS/qubes-desktop-linux-common#83", "perf", "mid", "Every disposable start waits for a useless appmenus update.")
s("QubesOS/qubes-linux-utils#156", "perf", "mid", "CPU cost of every qvm-copy and dom0 update transfer (#5866).")
s("QubesOS/qubes-core-admin#1006", "perf", "mid", "qmemman rebalances every qube on each meminfo update under the global lock (#11121).")
s("QubesOS/qubes-gui-agent-linux#280", "perf", "mid", "Grant churn on every GTK repaint in every GUI qube.")
for k in ("QubesOS/qubes-core-admin-client#541 QubesOS/qubes-core-admin-linux#250 QubesOS/qubes-core-agent-linux#709 "
          "QubesOS/qubes-core-admin#1007 QubesOS/qubes-core-agent-linux#707 QubesOS/qubes-core-agent-linux#706 "
          "QubesOS/qubes-gui-daemon#197").split():
    D[k] = ("perf", "low", "Measurable but narrow speedup (startup, one tool or one path).")

SUF = re.compile(r' \[(bug|sec|perf|feat):(low|mid|high)\]$')
def newtitle(t, kind, prio):
    t = SUF.sub('', t)
    if t.startswith('[low priority] '):
        t = t[len('[low priority] '):]
    m = re.match(r'perf\(([^)]+)\): (.*)$', t)
    if m:
        t = f"{m.group(1)}: {m.group(2)}"
    elif t.startswith('perf: '):
        t = t[len('perf: '):]
    return f"{t} [{kind}:{prio}]"

items = json.load(open('fresh.json'))
rows = []; missing = []
for i in items:
    k = f"{i['repo']}#{i['num']}"
    t = i['title']
    if k in D:
        kind, prio, reason = D[k]
    elif t.startswith('[low priority]'):
        kind, prio, reason = "bug", "low", "Existing [low priority] tag; tracker rates it LOW or hardening."
    else:
        missing.append(k); continue
    flag = ''
    if t.startswith('[low priority]') and prio != 'low':
        flag = f'CHANGED from [low priority] to {prio}'
    m = SUF.search(t)
    if m and (m.group(1), m.group(2)) != (kind, prio):
        flag = f'CHANGED from [{m.group(1)}:{m.group(2)}]'
    rows.append(dict(key=k, url=i['url'], pr=i['pr'], old=t, new=newtitle(t, kind, prio), kind=kind, prio=prio, reason=reason, flag=flag))
print("missing:", missing)
json.dump(rows, open('decisions.json', 'w'), indent=1)
from collections import Counter
print(len(rows), Counter((r['kind'], r['prio']) for r in rows))
print("unchanged:", sum(r['old'] == r['new'] for r in rows))
for r in rows:
    if r['flag']: print(r['flag'], r['key'])
for r in rows:
    if r['old'].startswith('perf') : print(r['old'], '->', r['new'])
