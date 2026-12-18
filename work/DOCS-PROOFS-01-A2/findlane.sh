#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
for d in BawdyAnarchist__quBSD__14-rebase-ff1a077 BawdyAnarchist__quBSD__x11-probe-host-chroot James333666999__qubes-core-wg__2 Kicksecure__privleap__12 Kicksecure__sdwdate__persisted-fast-grace Kicksecure__security-misc__fm-shim-symlink-newline Kicksecure__security-misc__pam-su-login-shell Kicksecure__security-misc__remount-secure-level-parsing QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes QubesOS__qubes-anaconda-addon__usb-keyboard QubesOS__qubes-anaconda__no-auto-oemdrv QubesOS__qubes-antievilmaid__49 QubesOS__qubes-app-linux-img-converter__mv-no-target-dir QubesOS__qubes-app-linux-pdf-converter__archive-exdev QubesOS__qubes-app-linux-pdf-converter__output-symlink QubesOS__qubes-app-linux-pdf-converter__pages-metadata QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf; do
  echo "== $d"
  find . -maxdepth 4 -type d -name "$d" 2>/dev/null | grep -v -E '^./(COUNCIL|GITHUB-SNAPSHOT|DOCS-|TRACKER-DOCS|JUDGE-QUEUE)' | head -4
done
cd /srv/qubes-lab/tracker
for d in BawdyAnarchist__quBSD__14-rebase-ff1a077 BawdyAnarchist__quBSD__x11-probe-host-chroot James333666999__qubes-core-wg__2 Kicksecure__privleap__12 Kicksecure__sdwdate__persisted-fast-grace Kicksecure__security-misc__fm-shim-symlink-newline Kicksecure__security-misc__pam-su-login-shell Kicksecure__security-misc__remount-secure-level-parsing QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes QubesOS__qubes-anaconda-addon__usb-keyboard QubesOS__qubes-anaconda__no-auto-oemdrv QubesOS__qubes-antievilmaid__49 QubesOS__qubes-app-linux-img-converter__mv-no-target-dir QubesOS__qubes-app-linux-pdf-converter__archive-exdev QubesOS__qubes-app-linux-pdf-converter__output-symlink QubesOS__qubes-app-linux-pdf-converter__pages-metadata QubesOS__qubes-app-linux-pdf-converter__password-needs-qpdf; do
  printf '%s: ' "$d"; git log --diff-filter=A --format='%h %cI %s' -- "proofs/$d/README.md" | tail -1
done
