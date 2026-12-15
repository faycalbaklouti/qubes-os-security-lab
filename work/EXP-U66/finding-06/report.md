# OpenBSD template, drop 2: minor packaging, install, and hygiene issues

Kind: bug, low (non-security packaging and usability items; tracker note only).

## Items observed in tester drop 2

- Repository default `enabled=1`: `dom0/qubes-bsd-guests.repo` is unchanged from drop 1 (`7c500898...`), so while the repo file and key remain in `/etc/qubes/repo-templates/`, `qvm-template` accepts that signing key for any template name. Shipping `enabled=0` with `--enablerepo=qubes-bsd-guests` narrows exposure.
- Install start timeout drops `qrexec`: on a slow Qubes 4.3.2 host, `qvm-template install` boots `openbsd-8` with `memory=400` and `qrexec_timeout=120`, times out waiting for `qrexec`, and `qvm_template_postprocess.py` deletes the `qrexec` feature (`logs/raw/A-install-drop2-v2.log`), requiring `qvm-features openbsd-8 qrexec 1` manually.
- `/etc/qubes-root-trim` never created: `qubes-rw-setup` checks `qubesdb-read /qubes-vm-type` to touch `/etc/qubes-root-trim`, but `/etc/rc.local` runs `qubes-rw-setup` before starting `qubes-supervise` (`qubesdb-daemon`), and `/etc/rc` has no root-trim hook (`logs/raw/B1-template-drop2.log`).
- RPM metadata version typo: `primary.xml.zst` and the RPM `%description` list `GUI agent 0.1.0.11`, while the shipped image installs `qubes-vm-gui-agent-0.1.0.12` (`logs/01-verify-drop2.log`, `logs/02-inspect-drop2.log`).
- Persistent drop 1 image leftovers: `/bsd.xen.prev` (Dec 1), `/bsd.xen.t13` (Nov 26), unowned `/usr/local/libexec/qubes/qrexec-fork-server` (231 KiB), `/etc/myname` = `obsd-img5b`, and deleted directory entries `/etc/qubes-rpc/ai.Exec` and `/usr/local/libexec/ai-exec` remain in the image. (The three drop 1 source-vs-image script diffs are fixed: 54 of 54 agent files and 9 of 9 overlay files now match git byte-for-byte.)
- `qubes-audio-agent` runs as `root` (`--privsep-user=root`) listening on world-accessible `/tmp/sndio/sock0` (`srw-rw-rw-`), which the project already notes as a follow-up in `common/audio-sndio/README.md`.
- `docs/TESTER-GUIDE.md` Known Issues still says window icons are switched off, whereas drop 2 turns `qubes-user-doas` on by default in app qubes and `qubes-icon-sender` now runs cleanly (`logs/raw/C-live-full.log`).

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
