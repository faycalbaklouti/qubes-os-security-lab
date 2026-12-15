# IF2 summary: user-reported fixes on the VM side (qubes-core-agent-linux, qubes-linux-utils)

Status: done. Two issues that users reported are fixed, built as RPMs and proven end to end in a private nested
Qubes OS 4.3.2 lab (KSM on at L0). Nothing was posted upstream; both PRs are queued for the judges. The lab is destroyed.

| Issue (reporter) | Fix | Before -> after in the lab | Public proof | Queue item |
|---|---|---|---|---|
| QubesOS/qubes-issues#10621 (rustybird) | qubes-core-agent-linux `qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog`, branch `fix-filecopy-gui-tree-check-error`, commit 6d3055a6 on main 573c5c05 (+18/-3) | Thunar "Copy to other qube" on a symlink to /dev/null: nothing on screen -> dialog `qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"`; exit status 1 and no qrexec call in both | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c5681caf5800eb3e592ca97fe99f939a31dd7141/proofs/QubesOS__qubes-issues__10621/README.md) | `JUDGE-QUEUE/items/IF2-10621-new-pr.json` |
| QubesOS/qubes-issues#10936 (unman) | qubes-linux-utils `qrexec-lib: name the refused symlink, not its target`, branch `fix-unpack-refused-symlink-name`, commit c90625c5 on main 3272160c (one line) | dom0 `qvm-copy-to-vm`: `link at "/tmp/if2-t10936/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop"` -> `link at "user/Desktop/Terminal.desktop"`; exit status 67 (copy still refused) in all runs | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b8394ac44f0f8b35c1be447eccd3ff7b083c4c58/proofs/QubesOS__qubes-issues__10936/README.md) | `JUDGE-QUEUE/items/IF2-10936-new-pr.json` |

## Where each claim is shown (paths relative to this lane dir)

- Triage of every candidate, with decision and reason: `triage.md`.
- Claims: `../ISSUE-FIX-CLAIMS.txt` has `QubesOS/qubes-issues#10621 IF2` and `#10936 IF2` (2026-12-12T23:46:53Z).
- #10621 before, official qubes-core-agent-4.3.48-1.fc44: `proof/QubesOS__qubes-issues__10621/logs/10621-before.log`
  (empty dom0 journal after the click, `exit status: 1`, `stderr was: qubes-fs-tree-check: Refusing to copy unsafe symbolic link "/home/user/foo"`,
  `no zenity process`); screenshot `proof/QubesOS__qubes-issues__10621/shots/10621-before-02-after-click.png`.
- #10621 after, 4.3.48-1.if2.1fix.fc44 installed in the template: `logs/10621-after.log` (process `zenity --error --no-markup --text=...`,
  empty journal, `exit status: 1`); screenshot `shots/10621-after-02-after-click.png`.
- #10621 other entry points: `logs/10621-entrypoints.log`: `.kde` without kdialog falls back to zenity; `.kde` with kdialog 26.08.3 runs
  `kdialog --error ...` (`shots/10621-after-kde-kdialog.png`); Debian 13 with zenity 4.1.90 (`shots/10621-after-debian13-dialog.png`;
  patched script copied over the packaged one, no .deb); a refused move leaves `foo` in place.
- #10621 regressions: `logs/regression-gui.log` with `shots/regression-gui-0[1-4]-*.png` (copy through the dom0 prompt, sha256 2e11e0a6... on
  both sides) and `logs/regression.log` R2-R4 (move, unsafe-name file via `qubes.Filecopy+allow-all-names`, directory with a relative symlink).
- #10936 before: `proof/QubesOS__qubes-issues__10936/logs/10936-before-official-4.3.19.log` and `10936-before-stock-4.3.20.log`;
  dom0 dialog `shots/10936-before-stock-4.3.20-dom0-dialog.png`.
- #10936 after: `logs/10936-after-fix-4.3.20-appvm-root.log` (only `qubes-utils*` changed, library sha256 dae9dd... -> ecfe72...) and
  `logs/10936-after-fix-template.log`; dom0 dialog `shots/10936-after-fix-4.3.20-dom0-dialog.png`.
- #10936 regression: `logs/regression.log` R5 (dom0 to VM copy with a relative in-tree symlink, exit status 0, link recreated).
- Builds: `logs/builds.log` in either proof folder (rpmbuild from the upstream specs in a Fedora 44 container; repo key and container setup
  in `logs/container-setup.log`); installation in the lab: `logs/install.log`.
- Checks: `proof/QubesOS__qubes-issues__10936/logs/unit-tests-qrexec-lib.log` (`make exit status: 0` on main and on the branch);
  `proof/QubesOS__qubes-issues__10621/logs/shellcheck.log` (ShellCheck 0.11.0, the CI command over 113 scripts, clean on main and the branch).
  `proof/QubesOS__qubes-issues__10936/logs/ci-checks.log` is the first raw run; its `exit=0` lines are tail's status, not make's.
- Environment: `logs/environment.log` in either proof folder (Qubes 4.3.2, dom0 kernel 6.18.64-1, Xen 4.19.6-7, KSM `run=1` at L0,
  QEMU `mem-merge=on`). Lab setup, including the lab-only LightDM autologin: `proof/QubesOS__qubes-issues__10621/logs/lab-setup.log`.
- Lab cleanup: `logs/cleanup.log` (QEMU gone, build container and `/srv/e2e/if2` removed, other labs untouched).
- Patches and bundles for the judges: `patches/` (git format-patch files and verified bundles; base and head SHAs in the manifests).
- Planned PR texts: `planned/pr-qubes-core-agent-linux-10621.md` and `planned/pr-qubes-linux-utils-10936.md` (generated from
  `planned/*.template.md` by `mkbodies.py`, traces taken from the scrubbed tracker copies).
- Scripts used for every run: `scripts/`.
- Tracker commits: c5681caf5800 (#10621) and b8394ac44f0f (#10936), logged in ACTIONS.md at 2026-12-13 00:31 UTC.

## Open for the judges and the orchestrator

- Title suffixes are proposals ([bug:mid] for #10621, [bug:low] for #10936); the skeptical priority judge decides.
- Pending in the queue: maintainer-view pre-review (rule 7e), line-by-line review (7d), clarity judgement, signing with C639016166787AC6.
- Not covered: Dolphin, Nautilus and Caja menus (they call the same scripts, which were run directly); no .deb builds; a Debian receiver for
  #10936 was not tested.
- Follow-ups seen but not done: QubesOS/qubes-issues#8807 asks for a more prominent console error in `qvm-copy`; dom0's qfile-dom0-agent
  4.3.26 shows a wrong "(error type: ...)" suffix, already reworked on qubes-core-admin-linux main but not released yet.

## Models

All work in this lane ran on anthropic/claude-opus-5-5. There were no refusals and no model fallback.
