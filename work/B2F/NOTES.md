# Lane B2F: quBSD `_is_x11_app` host-root chroot lead

Status: resolved, tracker only. No judge-queue item.

- Upstream fixed it on 12 Dec 2026 before we tested: `ac75170` (qb-cmd `_is_x11_app` -> `jexec`), `e1a07c9` (`exec.created` -> `jexec`). Upstream main `ff1a077` has no host-side chroot into a jail root left (remaining `chroot` uses: inside-jail `jexec ... chroot /compat/...`, `exec.prestart` trapdoor runs inside the jail, `ops.sh` chroots a fresh VM image built by the host; `qubsd_dump.sh` is unused legacy).
- Live run on FreeBSD 14.5-RELEASE-p5 (official CLOUDINIT-zfs qcow2, SHA-256 verified) with real `qb cmd`: old `341f635` probe = chroot("/qubsd/work"), no jail_attach, jailed=0; new `ff1a077` = jail_attach first, jailed=1. X11 classification identical for xclock/ls, native and `-L` compat.
- Flags: SCHG=sys protects /bin/sh, which, ldd, pkg (schg, securelevel 1) but `/var/run/ld-elf.so.hints` and `/usr/local/bin/*` stay jail-writable; SCHG=none: all writable. `/libexec/ld-elf.so.1` is schg from base.txz in both. No exploit built; no impact claimed.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/430d01a21076de68f8cb63fe36026aa0476a7587/proofs/BawdyAnarchist__quBSD__x11-probe-host-chroot/README.md
- Follow-up for the orchestrator (not posted): our PR BawdyAnarchist/quBSD#14 (head 86d7cc8, base f433e66) still carries the old host-chroot `_is_x11_app` and now conflicts with main in exec.created, exec.poststart, qb-cmd (git merge-tree). Upstream ff1a077 also added its own compat-name sanitization in exec.poststart ("sanitization guards for values pulled from a running cell"), which may overlap #13/#14. Any rebase must keep upstream's jexec version; per rule 7e do a maintainer-view review first, no instant push.
- Tracker correction: TRACKER-CORRECTIONS-PENDING row 27 and matrix-LEADS quBSD line can be marked resolved (fixed upstream in ac75170, live-checked).
