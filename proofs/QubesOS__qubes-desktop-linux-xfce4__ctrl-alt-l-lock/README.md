# Ctrl+Alt+L opened the logout dialog instead of locking the screen, and the fix makes it lock

On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the "Log out user" dialog, and the screen stays unlocked. With the fix, the shortcut locks the screen for new profiles and for existing profiles after the next login. This is [QubesOS/qubes-issues#10688](https://github.com/QubesOS/qubes-issues/issues/10688), which a user reported, and [QubesOS/qubes-desktop-linux-xfce4#39](https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39) is the fix. The test ran on Qubes OS 4.3.2 under QEMU/KVM. The full output is in [e2e.log](e2e.log).

The pull request and the issue were open on 18 December 2026. The head of the pull request, `ddf10bd4`, has the same tree as the tested commit, as the models section at the end of this page records.

## Cause and fix

The shortcut list shipped in `xfce4-settings-qubes` binds the same key twice: `<Primary><Alt>l` to `xflock4` and `<Control><Alt>L` to `xfce4-session-logout`. libxfce4ui parses both names with `gtk_accelerator_parse()`, which lowercases the key, so only one of them runs (`libxfce4kbd-private/xfce-shortcuts-grabber.c` lines 913 and 965 in libxfce4ui 4.18.6).

The fix is QubesOS/qubes-desktop-linux-xfce4 commit `2649e04ee12abc5b6e900b071a2d2dffec6f7583` on top of `main` (`ca3b66e`). It drops the `<Control><Alt>L` entry and adds an `update-xfce-config` step that removes it from existing users' lists when it still has the shipped value. Patch: [0001-Stop-binding-Ctrl-Alt-L-to-both-lock-and-logout.patch](0001-Stop-binding-Ctrl-Alt-L-to-both-lock-and-logout.patch).

## Result

| Package in dom0 | Ctrl+Alt+L | Screen afterwards |
|---|---|---|
| stock `xfce4-settings-qubes-4.2.5-1.fc41` (Qubes R4.3 repo) | "Log out user" dialog | not locked |
| build of `main` (`ca3b66e`) | "Log out user" dialog | not locked |
| build of the fix, profile from before the update, after logging in again | screen locks | locked, password prompt on the next key |
| build of the fix, new profile | screen locks | locked |

The user's custom bindings after login with the stock package, from `e2e.log`:

```text
/commands/custom/<Control><Alt>L           xfce4-session-logout
/commands/custom/<Primary><Alt>Delete      xflock4
/commands/custom/<Primary><Alt>l           xflock4
/commands/custom/XF86LogOff                xfce4-session-logout
```

Ctrl+Alt+L with the stock package, then with the fix and the same profile:

```text
2026-12-13T02:28:37Z keys pressed together: ctrl alt l
2026-12-13T02:28:40Z full-screen capture: screens/1-stock-ctrl-alt-l.png
2026-12-13T02:28:40Z The screensaver is inactive
[...]
2026-12-13T02:30:35Z keys pressed together: ctrl alt l
2026-12-13T02:30:38Z full-screen capture: screens/3-fix-ctrl-alt-l.png
2026-12-13T02:30:38Z The screensaver is active
```

Regression checks on the fix build: Ctrl+Alt+Delete still locks, `xfce4-session-logout` (the panel's action) still shows the logout dialog, and Super+M still opens the Qubes app menu. `update-xfce-config` keeps a `<Control><Alt>L` binding the user changed: only the shipped value is removed, and a second run changes nothing.

```text
update-xfce-config keeps a binding the user changed:
case A: the user bound <Control><Alt>L to their own command
  update-xfce-config rc=0, value now: xfce4-terminal, step 4
case B: the entry still has the shipped value
  update-xfce-config rc=0, value now: Property "/commands/custom/<Control><Alt>L" does not exist on channel "xfce4-keyboard-shortcuts"., step 4
case C: running it again changes nothing
```

The stock package was installed again at the end (`rpm -V xfce4-settings-qubes` clean).

Screenshots (full screen, QEMU screendump of the dom0 display):

| Before (stock and main) | After (fix) |
|---|---|
| ![stock](screens/1-stock-ctrl-alt-l.png) | ![locked](screens/3-fix-ctrl-alt-l.png) |
| ![main](screens/2-main-ctrl-alt-l.png) | ![unlock prompt](screens/3-fix-unlock-prompt.png) |

## Environment

- Qubes OS 4.3.2 running nested under QEMU/KVM: dom0 Linux 6.18.64-1.qubes.fc41, Xen 4.19.6.
- KSM was on at the outer host (L0). The test checks which command a key runs, not timing or memory use.
- dom0 packages: libxfce4ui-4.18.6-2.fc41, xfce4-settings-4.18.6-2.fc41, xfce4-session-4.18.4-3.fc41, xfce4-screensaver-4.18.4-5.fc41, xfwm4-4.18.0-4.fc41, qubes-core-dom0-4.3.53-1.fc41.
- Keys were sent with QMP `send-key` (PS/2 keyboard events, the same input path as a physical keyboard in dom0), and frames taken with QMP `screendump`.
- The stock RPM is the signed package from `yum.qubes-os.org/r4.3/current/host/fc41`. Its header digest matches the one dom0 had installed.
- Both test builds used `git archive`, the repo's `xfce4-settings-qubes.spec.in` and rpmbuild in a Fedora 41 container ([scripts/build-rpm.sh](scripts/build-rpm.sh)). `4.2.5-1.0.if9base` is the build of `main`, and `4.2.5-1.1.if9fix` the build of the fix. Checksums are in [SHA256SUMS](SHA256SUMS).

## How it was run

[scripts/e2e-10688.sh](scripts/e2e-10688.sh) drives the whole run from the host that runs the nested system. It installs each package and logs out and back in at the greeter, typing the password through QMP. It lists the bindings with `xfconf-query -c xfce4-keyboard-shortcuts -l -v`, presses the keys, takes the screenshots and asks `xfce4-screensaver-command -q`. The dom0 side helpers are [scripts/dom0-helper-h.sh](scripts/dom0-helper-h.sh) and [scripts/dom0-run-as-user-u.sh](scripts/dom0-run-as-user-u.sh). Full output: [e2e.log](e2e.log). Folded copies for a PR body: [traces.md](traces.md).

## Not covered

- The VM templates that also get this package (Xfce in a qube) were not tested.
- The `release4.3` branch was not built. The commit doesn't cherry-pick onto it directly, because `release4.3` lacks the Super+M step (`df3423e`). It applies cleanly after that commit.
- The issue title says Ctrl+Shift+L. That key is not bound at all, before or after the change (checked on stock).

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

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
