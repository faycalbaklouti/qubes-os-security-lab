#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT || exit 1
python3 - <<'PY'
import json,glob,re,os
idx=json.load(open('INDEX.json'))
print('taken_at', idx.get('taken_at'), 'items', len(idx.get('items', idx)) if isinstance(idx, dict) else len(idx))
dirs = ["BawdyAnarchist__quBSD__14-rebase-ff1a077","BawdyAnarchist__quBSD__14","BawdyAnarchist__quBSD__issue-13","BawdyAnarchist__quBSD__x11-probe-host-chroot","Gizooyx__qubes-os-helper__2","James333666999__qubes-core-wg__2","Kicksecure__open-link-confirmation__6","Kicksecure__open-link-confirmation__issue-5","Kicksecure__privleap__12","Kicksecure__sdwdate__persisted-fast-grace","Kicksecure__security-misc__fm-shim-symlink-newline","Kicksecure__security-misc__pam-su-login-shell","Kicksecure__security-misc__remount-secure-level-parsing","Kicksecure__systemcheck__8","Kicksecure__systemcheck__issue-7","Kicksecure__tor-control-panel__7","Kicksecure__tor-control-panel__issue-6","QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes","QubesOS__qubes-anaconda-addon__usb-keyboard","QubesOS__qubes-anaconda__no-auto-oemdrv","QubesOS__qubes-antievilmaid__49","QubesOS__qubes-app-linux-img-converter__mv-no-target-dir","QubesOS__qubes-app-linux-pdf-converter__archive-exdev","QubesOS__qubes-app-linux-pdf-converter__output-symlink","QubesOS__qubes-app-linux-pdf-converter__pages-metadata","QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf"]
pat = re.compile(r'https://github\.com/faycalbaklouti/qubes-os-security-lab/[^\s)\]>"\\]*')
hits = {}
for f in sorted(glob.glob('*.json')):
    if f == 'INDEX.json': continue
    try: s = open(f).read()
    except Exception as e: continue
    for m in pat.finditer(s):
        u = m.group(0)
        for d in dirs:
            if '/proofs/'+d+'/' in u or u.endswith('/proofs/'+d):
                hits.setdefault(d, set()).add((f, u))
for d in dirs:
    print('==', d)
    for f,u in sorted(hits.get(d, [])):
        print('   ', f, u)
PY
