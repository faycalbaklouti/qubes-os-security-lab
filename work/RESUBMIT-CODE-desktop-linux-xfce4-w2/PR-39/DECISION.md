# PR 39: keep the code

QubesOS/qubes-desktop-linux-xfce4#39, "Stop binding Ctrl+Alt+L to both lock and logout [bug:mid]"
Head 4fdf2b8c6999e8ddc88f1bc2e40b6edc0da7fd2a, tree 838f32e190b479976d8fcb96384f661a4b6e21e7, parent = upstream `main` ca3b66e8c793 (unchanged since 16 Nov 2026).
Decided by Claude Opus 5.5 as code author on 15 Dec 2026 (the writer gate chose Opus 5.5 while Fable 5.2 access is constrained). The current code was written by Claude Opus 5.5 in lane IF9 on 13 Dec (attribution record RESUBMIT-ATTRIB/attribution.json, entry 223).

## State of the PR (read 15 Dec 15:20 UTC; GitHub snapshot taken 14:13 UTC)

- No review and no comment by anyone since it opened on 13 Dec 15:34 UTC. Nobody asked for a change, so no reply is owed.
- The issue, QubesOS/qubes-issues#10688, was reported by a user (jamke, 16 Feb 2026), is open and unassigned (`P: default`, `needs diagnosis`, `affects-4.3`). Its only comments are ben-grande's "Unsure if this is a Qubes issue" and the reporter's answer, both from February. The timeline's only cross-reference is our PR. Not a duplicate.
- CI on the PR (GitLab pipeline 3192441411, 13 Dec): all 23 jobs passed (sources; build and install on host-fc41, vm-fc44, vm-fc45, vm-bookworm, vm-trixie, vm-forky, vm-noble, vm-archlinux; repro on six of them). `policy/qubesos/code-signing` success; `maintainer-tag` pending.
- It merges cleanly with `main` and with the two other open PRs, #34 and #36 (`git merge-tree`, logs/merge-tree.txt).

## Owner note (C1.2)

1. Owner: the shipped default list `xfce4-keyboard-shortcuts.xml` holds the binding for new profiles. `update-xfce-config` owns changing it in existing profiles: it runs at every Xfce login (`qubes-update-xfce-config.desktop`) and applies numbered steps once per user.
2. Existing helper: `reset_xfcommand_if_default` (update-xfce-config:29-34) removes a command binding from the user's `custom` and `default` lists, only while it still has the shipped value.
3. Siblings: steps 1 and 2 (Demi Marie Obenour, 6a11776 and a9a04a3, 2020, merged by marmarek) change shipped bindings with that helper; step 3 (df3423e, 2026) adds a binding behind its own guard. Nothing else in the repository touches key bindings.
4. Places this patch changes: `xfce4-keyboard-shortcuts.xml` (one property line), `update-xfce-config` (step 4 and the step counter, 3 to 4).

Duplication count (C3.7):
- `reset_xfcommand_if_default` calls: 3 on base, 4 on head. One call per changed shipped default; the logic stays in the helper.
- `<Control><Alt>L` entries: 1 on base (the XML line); on head 0 in the XML and 1 in update-xfce-config (the migration of that entry).
- `UPDATE_CONFIG_DONE=` assignments: 1 on base, 1 on head. No new loop, condition, helper or file.

Size: `git diff --shortstat origin/main`: 2 files changed, 5 insertions(+), 2 deletions(-) before and after this lane (nothing changed). Numstat counts 7 changed lines, style_check 6 code lines (it skips the comment). The repository has no tests (guide: "Test: none; check in an Xfce session on a new and an existing profile").

## Why the code stays

The cause is two entries for one key in the shipped list: `<Primary><Alt>l` runs `xflock4` and `<Control><Alt>L` runs `xfce4-session-logout`. libxfce4ui's grabber parses both with `gtk_accelerator_parse()` (libxfce4ui-4.18.6 `libxfce4kbd-private/xfce-shortcuts-grabber.c:965`), and GTK 3 lowercases the key (`gtk/gtkaccelgroup.c:1429` on gtk-3-24), so only one command runs; on R4.3 it was the logout dialog in both logins of the proof. The entry is not upstream's: libxfce4ui 4.12.1, 4.18.6 and master have none. It came from Fedora's downstream `libxfce4ui-4.12.1-keyboard-shortcuts.patch` in 4.12.1-3 (Fedora 23, the base of R3.2's dom0), which Qubes copied in 6d5525c (13 Nov 2016, "No (intentional) difference from original file provided by libxfce4ui-4.12.1-3"). Fedora removed that same line in 4.12.1-5 on 23 Jul 2016, "Fixes bug #1229218" (Red Hat bug "Conflicting default keyboard shortcuts": Ctrl-Alt-L bound to both xfce4-session-logout and xflock4).

Removing the line fixes new profiles. Existing profiles hold their own copy: when `/commands/custom/override` is unset, libxfce4ui copies `/commands/default` into `/commands/custom` (`xfce-shortcuts-provider.c:161-162` and `421-448` in 4.18.6), and the proof's profile shows `/commands/custom/<Control><Alt>L` after the first login. So existing users also need the migration, and the repository's way to do that is the next numbered step with the reset helper, which leaves a binding the user changed alone. That is the whole change, in the two places that own the state, with the helper the repository already has. I would write the same change.

Alternatives I checked and would not use:
- Only the XML line: every existing install keeps the bug, the reporter's included. The guide lists "a changed default without a migration step or a note on existing users" under Avoid; kde#21: "This doesn't really work for existing installs".
- Pointing `<Control><Alt>L` at `xflock4` instead of removing it: two entries for one key remain, which neither upstream nor Fedora (since 4.12.1-5) has.
- Rewording the step comment ("logged out" where the shortcut opened the logout dialog) or adding the Fedora history to the commit message: wording only. A force-push would replace a signed commit nobody has reviewed and need a new proof run and shape round. The Fedora history goes to FACTS.md for the PR text instead.

## Must keep working (C1.5) and where it was checked

| Item | Evidence |
|---|---|
| Ctrl+Alt+Delete still locks | proof run 4 |
| Logout dialog from the panel action (`xfce4-session-logout`); `XF86LogOff` binding unchanged | proof run 4; binding lists of runs 3 and 5 |
| Super+M (step 3) still opens the app menu | proof run 4 |
| A user who bound Ctrl+Alt+L to their own command keeps it | proof run 4, case A |
| A second run of update-xfce-config changes nothing | proof run 4, case C |
| A new profile gets the fixed list | proof run 5 |
| Builds and installs on every packaged target | GitLab pipeline 3192441411, 23 jobs passed |
| Not run | an Xfce session inside a qube; release4.3 (no backport in this PR) |

The proof ran on commit 2649e04, whose tree is 838f32e1, the PR head's tree (logs/tree-check.txt). Upstream `main` has not moved since, so the proof stands for the tree that ships; no new lab run is needed for a keep.

## Mechanical checks (15 Dec, this lane)

- `style_check.py --kind commit-msg --repo QubesOS/qubes-desktop-linux-xfce4`: 0 failures, 0 warnings (subject 47 characters; repository median 34, p90 47). The D0 detectors were skipped: spaCy isn't installed on this host.
- `style_check.py --kind shape --git <PR head> --base origin/main`: 0 failures, 1 WARN `same-stmt` (update-xfce-config:52, `reset_xfcommand_if_default S S` written 3 or more times). Answer: it is the fourth call of the repository's own migration helper, one call per migrated default as in steps 1 and 2; there is nothing to fold.
- `shellcheck -x -e SC1117 update-xfce-config`: the same 6 findings on base and head (SC3043 for `local` five times, SC2145 at line 32), none from this change. `sh -n`: clean on both.
- Identity: author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer, signed with C639016166787AC6 (GitHub's code-signing check passed).

## Decision

Keep: queue a pr-keep item, push nothing, and have the prose step write the body again from FACTS.md. The shape round (council, `--kind shape`) on tree 838f32e1 decides; a "shrink" sends this back to a rewrite.
