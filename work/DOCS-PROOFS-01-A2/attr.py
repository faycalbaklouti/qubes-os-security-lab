
import json, sys, re
d = json.load(open("/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution-v1.json"))
dirs = ["BawdyAnarchist__quBSD__14-rebase-ff1a077","BawdyAnarchist__quBSD__14","BawdyAnarchist__quBSD__issue-13","BawdyAnarchist__quBSD__x11-probe-host-chroot","Gizooyx__qubes-os-helper__2","James333666999__qubes-core-wg__2","Kicksecure__open-link-confirmation__6","Kicksecure__open-link-confirmation__issue-5","Kicksecure__privleap__12","Kicksecure__sdwdate__persisted-fast-grace","Kicksecure__security-misc__fm-shim-symlink-newline","Kicksecure__security-misc__pam-su-login-shell","Kicksecure__security-misc__remount-secure-level-parsing","Kicksecure__systemcheck__8","Kicksecure__systemcheck__issue-7","Kicksecure__tor-control-panel__7","Kicksecure__tor-control-panel__issue-6","QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes","QubesOS__qubes-anaconda-addon__usb-keyboard","QubesOS__qubes-anaconda__no-auto-oemdrv","QubesOS__qubes-antievilmaid__49","QubesOS__qubes-app-linux-img-converter__mv-no-target-dir","QubesOS__qubes-app-linux-pdf-converter__archive-exdev","QubesOS__qubes-app-linux-pdf-converter__output-symlink","QubesOS__qubes-app-linux-pdf-converter__pages-metadata","QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf"]
print("generated", d.get("generated") or d.get("generated_at"), "keys", list(d.keys())[:8])
hits = {x: [] for x in dirs}
for x in d["attribution"]:
    for step, lst in x.get("steps", {}).items():
        for e in (lst if isinstance(lst, list) else [lst]):
            if not isinstance(e, dict): continue
            blob = json.dumps(e)
            for dn in dirs:
                if dn in blob:
                    hits[dn].append((x["item"], step, e.get("model"), e.get("share"), str(e.get("session_or_lane"))[:50], str(e.get("basis"))[:160]))
for dn in dirs:
    print("==", dn)
    seen = set()
    for h in hits[dn]:
        k = h[:5]
        if k in seen: continue
        seen.add(k)
        print("   ", h)
