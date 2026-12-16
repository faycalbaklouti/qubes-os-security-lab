# Ctrl+Alt+L opens the logout dialog instead of locking the screen (QubesOS/qubes-issues#10688)

On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the "Log out user" dialog and the screen stays unlocked. The shortcut list shipped in `xfce4-settings-qubes` binds the same key twice: `<Primary><Alt>l` to `xflock4` and `<Control><Alt>L` to `xfce4-session-logout`. libxfce4ui parses both names with `gtk_accelerator_parse()`, which lowercases the key, so only one of them runs (`libxfce4kbd-private/xfce-shortcuts-grabber.c` lines 913 and 965 in libxfce4ui 4.18.6).

The fix is QubesOS/qubes-desktop-linux-xfce4 commit `2649e04ee12abc5b6e900b071a2d2dffec6f7583` on top of `main` (`ca3b66e`): it drops the `<Control><Alt>L` entry and adds an `update-xfce-config` step that removes it from existing users' lists when it still has the shipped value. Patch: [0001-Stop-binding-Ctrl-Alt-L-to-both-lock-and-logout.patch](0001-Stop-binding-Ctrl-Alt-L-to-both-lock-and-logout.patch).

## Result

| Package in dom0 | Ctrl+Alt+L | Screen afterwards |
|---|---|---|
| stock `xfce4-settings-qubes-4.2.5-1.fc41` (Qubes R4.3 repo) | "Log out user" dialog | not locked |
| build of `main` (`ca3b66e`) | "Log out user" dialog | not locked |
| build of the fix, profile from before the update, after logging in again | screen locks | locked, password prompt on the next key |
| build of the fix, new profile | screen locks | locked |

Regression checks on the fix build: Ctrl+Alt+Delete still locks, `xfce4-session-logout` (the panel's action) still shows the logout dialog, Super+M still opens the Qubes app menu, and `update-xfce-config` keeps a `<Control><Alt>L` binding the user changed (only the shipped value is removed; a second run changes nothing). The stock package was installed again at the end (`rpm -V xfce4-settings-qubes` clean).

Screenshots (full screen, QEMU screendump of the dom0 display):

| Before (stock and main) | After (fix) |
|---|---|
| ![stock](screens/1-stock-ctrl-alt-l.png) | ![locked](screens/3-fix-ctrl-alt-l.png) |
| ![main](screens/2-main-ctrl-alt-l.png) | ![unlock prompt](screens/3-fix-unlock-prompt.png) |

## Environment

Nested Qubes OS 4.3.2 lab: dom0 Linux 6.18.64-1.qubes.fc41, Xen 4.19.6, under QEMU/KVM on an AWS host with KSM on at L0 (KSM doesn't matter for this test: it checks which command a key runs). dom0 packages: libxfce4ui-4.18.6-2.fc41, xfce4-settings-4.18.6-2.fc41, xfce4-session-4.18.4-3.fc41, xfce4-screensaver-4.18.4-5.fc41, xfwm4-4.18.0-4.fc41, qubes-core-dom0-4.3.53-1.fc41. Keys were sent with QMP `send-key` (PS/2 keyboard events, the same input path as a physical keyboard in dom0) and frames taken with QMP `screendump`.

The stock RPM is the signed package from `yum.qubes-os.org/r4.3/current/host/fc41`; its header digest matches the one dom0 had installed. The two test builds (`4.2.5-1.0.if9base` from `main`, `4.2.5-1.1.if9fix` from the fix) were built from `git archive` and the repo's `xfce4-settings-qubes.spec.in` with rpmbuild in a Fedora 41 container ([scripts/build-rpm.sh](scripts/build-rpm.sh)); checksums in [SHA256SUMS](SHA256SUMS).

## How it was run

[scripts/e2e-10688.sh](scripts/e2e-10688.sh) drives the whole run from the lab host: it installs each package, logs out and back in at the greeter (typing the password through QMP), lists the bindings with `xfconf-query -c xfce4-keyboard-shortcuts -l -v`, presses the keys, takes the screenshots and asks `xfce4-screensaver-command -q`. dom0 side helpers: [scripts/dom0-helper-h.sh](scripts/dom0-helper-h.sh) and [scripts/dom0-run-as-user-u.sh](scripts/dom0-run-as-user-u.sh). Full output: [e2e.log](e2e.log). Folded copies for a PR body: [traces.md](traces.md).

## Not covered

The VM templates that also get this package (Xfce in a qube) were not tested. The `release4.3` branch was not built: the commit doesn't cherry-pick onto it directly because `release4.3` lacks the Super+M step (`df3423e`), and it applies cleanly after that commit. The issue title says Ctrl+Shift+L; that key is not bound at all, before or after the change (checked on stock).

<!-- models: QubesOS/qubes-desktop-linux-xfce4#39 -->
## Models used for each step of QubesOS/qubes-desktop-linux-xfce4#39

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none: reported by a user (QubesOS/qubes-issues#10688). The cause was traced by Claude Opus 5.5 in lane IF9 (self-report, no transcript). |
| verification | Claude Opus 5.5 in lane IF9, end-to-end nested-lab proof (self-report, no transcript). The proof is reused because the tree is byte-identical. Tree identity and CI (GitLab pipeline 3192441411, 23/23) were checked by Claude Opus 5.5 in lane RESUBMIT-V3-desktop-linux-xfce4. |
| code | Claude Opus 5.5 in lane RESUBMIT-V3-desktop-linux-xfce4 (this session, /srv/lanes/RESUBMIT-V3-desktop-linux-xfce4/out.jsonl): written again from main. The lines and tree are the same as IF9's earlier commit, also Claude Opus 5.5 by self-report. |
| review | Claude Opus 5.5: judge JQ-IF9, 13 Dec, GPT 6.3 Astra: council plan round 1 and shape round 2 (ship, tree 838f32e1) in this lane, GPT 6.3 Astra: prose cut and reader round, body round 1, in this lane, GPT 6.3 Astra: hold-fix plan round, body round 2, in this lane, GPT 6.3 Astra: hold-fix prose cut and reader round, body round 3 (clean), in this lane, Claude Opus 5.5: hold fix round 2 in this lane, no new council round (cut text restored, orchestrator decision) |
| text | Claude Opus 5.5: prose_writer.py draft, the hold-fix edits (proof link, disclosure sentence, backticks) and the edits after each cut, recorded in body rounds 1 and 3. GPT 6.3 Astra made the cut-only rounds 1 and 3. |
| kind judgement | Claude Opus 5.5: judge JQ-IF9 set [bug:mid] on 13 Dec, kept by Claude Opus 5.5 in this lane. |
<!-- /models: QubesOS/qubes-desktop-linux-xfce4#39 -->
