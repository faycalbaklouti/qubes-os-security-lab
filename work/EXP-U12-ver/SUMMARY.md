# EXP-U12-ver: verification of EXP-U12's 4 findings (12 Dec 2026)

Environment for every live run: nested Qubes OS 4.3.2 lab on aws3 (`lab1`, KVM, KSM on at L0), dom0
`qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-7.fc41`, dom0 boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`.
(aws4's lab was too full to start two qubes; aws3's lab was used instead.) Real cross-qube qrexec calls, not local
invocations of the service script. All throwaway qubes (`e2e-u12v-*`), cloned templates and the policy file
`29-e2e-u12v.policy` were removed; base templates untouched (`qvm-ls | grep -c e2e-u12v` = 0, policy count 0).

| ID | Verdict | Kind:priority | Upstream action |
|---|---|---|---|
| EXP-U12-01 qubes-open runs `.desktop` | CONFIRMED live on fedora-44-xfce and debian-13-xfce (both stock); fix verified with a built RPM (Fedora) and the patched script (Debian) | `[bug:mid]` (sec:mid defensible; judge) | PR planned, new 7-line fix replaces EXP-U12's patch; plus an in-place correction of qubes-issues#11364's body |
| EXP-U12-02 pdf-converter output symlink | CONFIRMED live (shipped 2.2.1 and built main 2.2.2 overwrite the target; built main+fix doesn't) | `[bug:low]` | PR planned, 6-line fix replaces EXP-U12's patch; no conflict with our #67 |
| EXP-U12-03 qopen-in-vm `%.248s` | CONFIRMED but only visible with a read-only leaf dir under a writable parent on a >248-byte path | (would be `[bug:low]`) | tracker only |
| EXP-U12-04 `chown -h` + Nautilus `recent://` | not re-run; judged on source | (would be `[bug:low]`) | tracker only (see below) |

## EXP-U12-01

Upstream check: no duplicate in qubes-issues (searched exo-open, qubes-open desktop, DE=generic, OpenInVM desktop,
open/closed). Related: #6884 (marmarek: on Xfce xdg-open "(rightfully) uses exo-open"), #10797/PR #642 (pidwait for
exo-open/kde-open), #11364 (our Windows issue, where our body and first comment said Linux qubes are not affected:
wrong for Xfce, correction planned). `DE=generic` came from dca52659 (2016) to avoid DE-specific openers; xdg-utils
1.2.1 `detectDE()` lets `XDG_CURRENT_DESKTOP` override it, so the intent is silently lost. Open PRs on
qubes-core-agent-linux: none touch `qubes-rpc/qubes-open` (#684 adds a separate `qubes-open-files`).

Live (real `qvm-open-in-vm` src -> dst, policy allow):

    [stock-fc44] qvm-open-in-vm --view-only report.desktop: ... marker='uid=1000(user) gid=1000(user) groups=1000(user),98(qubes) ...'
    [fixed-fc44]   dst dialog: 1117 /usr/bin/zenity --error --text Unable to handle mimetype of the requested file (exit status: 256)!
    [fixed-fc44] qvm-open-in-vm --view-only report.desktop: ... marker='NO-MARKER'
    [stock-deb13] qvm-open-in-vm --view-only report.desktop: ... marker='uid=1000(user) gid=1000(user) groups=1000(user),989(qubes)'
    [fixed-deb13] qvm-open-in-vm --view-only report.desktop: ... marker='NO-MARKER'
    regression (both, stock and fixed): hello.txt/page.html/doc.pdf/pic.png open in geany|mousepad / firefox(-esr) / atril / ristretto|firefox-esr

EXP-U12 claims checked and corrected: `.DESKTOP`/`.kdelnk` do NOT execute on stock (they go to `xfce4-panel
--add=launcher`, which on Fedora hangs ~60 s with no panel running and on Debian exits). EXP-U12's "live" run called
`/etc/qubes-rpc/qubes.OpenInVM` locally inside one qube with a crafted header; this lane used real cross-qube calls.

Maintainer-view review of EXP-U12's patch: rejected. It added a 40-line Python `is_desktop_launcher()` with a
suffix denylist (`.desktop/.kdelnk/.theme`), realpath/symlink handling and URL parsing, plus a Python start-up per
open (omeg on core-agent-windows#21 rejected extension denylists). Replacement (`fix01-main.patch`): before
`xdg-open`, refuse when `xdg-mime query filetype "$1"` is `application/x-desktop` (7 lines of shell, no new helper;
xdg-mime uses the same DE detection as xdg-open, gio on Xfce/GNOME, so it sees `*.desktop` exactly when exo-open
would). Restoring `DE=generic` (unsetting `XDG_CURRENT_DESKTOP`) was considered and not chosen: it changes the
opener for every file type on every desktop and contradicts #6884's accepted design.

Build: `qubes-core-agent-4.3.48-1.u12v.fc44` from v4.3.48 + fix (Fedora 44 container, repo spec), sha256
`5c05e098...a901f`. Not covered: GNOME/KDE/Whonix templates, disposable target, screenshot (nested lab QMP shows the
VGA console only), Debian .deb build (script overlay with hashes instead).

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md

## EXP-U12-02

Upstream: main `7ea66b6b668d` (2.2.2, 10 Dec) has the same `_start()` code. Our open PR #67 changes `_archive()`;
EXP-U12's patch also changed `_archive()` (conflict, and the archive dir isn't attacker-controlled), so it was
dropped. Replacement: remove a symlink at the destination before `shutil.move()` (keeps the existing overwrite of a
regular file; no new exception path) plus one unit test. PR #67 applies cleanly on top.

Live (real disposable through `qubes.PdfConvert`, `/tmp` st_dev 44 vs `/home` 51728):

    [before-shipped-2.2.1] canary after: %PDF-1.4.% created by Pillow PDF driver.
    [before-main-2.2.2] canary after: %PDF-1.4.% created by Pillow PDF driver.
    [after-fix-2.2.2] canary after: SAFE canary 1797097572.
    [after-fix-2.2.2] output: -rw-r--r--. 1 user user 24596 Dec 12 17:46 doc.trusted.pdf; type: PDF document, version 1.4, 1 page(s)
    regression plain/a.pdf rc=0 -> PDF document, version 1.4, 1 page(s) (all three)

Unit tests (uid 1000): main 95 passed; test only 1 failed (`b'sanitized' != b'canary'`); fix 96 passed.
Realism: needs an archive (tar keeps absolute symlinks) unpacked in the calling qube; `qvm-copy` can't deliver it.
Content written is the converted PDF. `[bug:low]`.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f1e5ad2076bcc2d272ac70b395d67f5c577fb55/proofs/QubesOS__qubes-app-linux-pdf-converter__output-symlink/README.md

## EXP-U12-03

Confirmed with the shipped binary vs a binary built from v4.3.48 + `fix03-main.patch` (4-line fix: keep the
directory part, limit only the last component). Case A (deep path, writable dirs) works on stock: the temp file is
created in a parent dir and renamed over the original, so users don't notice. Case B (read-only leaf dir, writable
parent) fails on stock with `Fatal error: rename (Permission denied)` and leaves a stray `ddd…d.XXXXXX` file; fixed
binary falls back to `/tmp` as designed. EXP-U12's extra parts (UTF-8 boundary loop, `free()`s in a process about to
exit) are unnecessary. Verdict: real regression of 08d3efbe (Sep 2026), very low impact; tracker only under ben's
"less PRs, more quality". If a maintainer wants it, the patch is ready (applies on main, also on top of fix01).

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bc7fb6084ba2b3f6b9a2ad117dec8cbc899d6d35/proofs/QubesOS__qubes-core-agent-linux__qopen-in-vm-long-path/README.md

## EXP-U12-04

Not submitted, not published as a proof. Reasons: (1) the `chown -h` part only matters when a template switch
changes the user's UID/GID (all Qubes-built templates use uid 1000) AND the qube lacks passwordless root (default has
it, so user -> root is no boundary); EXP-U12's "live" result ran the function on a temp dir, not a real UID-changing
template switch. (2) The Nautilus `recent://` percent-decoding bug is real but only for Nautilus's Recent view on
GNOME templates, unrelated to (1), and `qvm_dvm_nautilus.py` is rewritten by open PR #684. Bundling both in one
patch broke the one-problem rule. If anything, `-h` on the two `xargs chown/chgrp` lines is an obvious 2-character
hardening a maintainer could take in passing; not worth a standalone PR now.

## Planned texts and queue

- `pr01-body.md` + `pr01-meta.md` + `fix01-main.patch` -> JUDGE-QUEUE `EXP-U12-ver-qubes-open-desktop`
- `issue11364-edit.md` -> JUDGE-QUEUE `EXP-U12-ver-11364-correction` (after the PR exists)
- `pr02-body.md` + `pr02-meta.md` + `fix02-main.patch` -> JUDGE-QUEUE `EXP-U12-ver-pdf-output-symlink`
