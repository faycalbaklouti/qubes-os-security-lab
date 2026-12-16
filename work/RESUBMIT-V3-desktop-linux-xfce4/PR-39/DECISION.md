# PR 39: same change, written again in this lane

QubesOS/qubes-desktop-linux-xfce4#39, "Stop binding Ctrl+Alt+L to both lock and logout [bug:mid]".
PR head read: `4fdf2b8c6999e8ddc88f1bc2e40b6edc0da7fd2a` (tree `838f32e190b479976d8fcb96384f661a4b6e21e7`), base `main` `ca3b66e8c793c9b0e51f04227128d3a7a83f38fd`, which hasn't moved since 16 Nov 2026 (fetched 16 Dec 06:17 UTC).
Decided and written by Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; the writer gate found Fable unavailable at lane start, err.log 06:10:52Z).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:11Z
guide read: qubes-desktop-linux-xfce4 (references/repos/qubes-desktop-linux-xfce4.md, families/desktop-ui.md) 2026-12-16T06:11Z

## State of the PR

- GitHub snapshot of 16 Dec 05:11 UTC: no review and no comment since it opened on 13 Dec 15:34 UTC. Nobody asked for a change, so no reply is owed.
- Issue QubesOS/qubes-issues#10688 was reported by a user (jamke), is open and unassigned. The only linked PR is ours. Not a duplicate.
- Earlier records: IF9 (opened it, judge JQ-IF9), RESUBMIT-CODE-desktop-linux-xfce4-w2 (decided keep, shape round 2 on tree 838f32e1; its plan round 1 stopped before any critic ran), TIGHTEN-POSTS r18 (held, superseded).

## Why the code is written again

The code on the branch was written by lane IF9 (Claude Opus 5.5 by its own SUMMARY.md). attribution.json marks that as `self-report`, "no session record". There's no IF9 transcript on aws2 (`/srv/lanes/IF9` doesn't exist), and DEEP-ATTRIB.md says lane transcripts outside the workstation weren't searched. The brief says code whose transcript is missing is written again in this lane, keeping the behaviour, the tests and the commit layout.

So in this session I checked out `main`, made the two edits myself with the editor and wrote the commit message myself. The edits are the change I'd write (reasons below), so the code lines are the same as before and the tree is the same: `838f32e190b479976d8fcb96384f661a4b6e21e7`. The commit is new (`a5444463d4b4f18dddf129a7c09d4e3eb807e40d`, unsigned, the judge signs), so this is a `pr-revision` with a force-push of one commit whose tree is unchanged.

The commit message changed in two places: it says Ctrl+Alt+L "opens the logout dialog" (the old text said the same), and it says the entry "came from a Fedora patch to libxfce4ui 4.12.1" instead of "Fedora's libxfce4ui 4.12.1 package". Two sentences are split where the checker flagged a semicolon.

## Owner note (C1.2)

1. Owner: `xfce4-keyboard-shortcuts.xml` holds the shipped default list for new profiles. `update-xfce-config` owns changing it in existing profiles: it runs at each Xfce login and applies numbered steps once per user.
2. Existing helper: `reset_xfcommand_if_default` (update-xfce-config:29-34) removes a command binding from the user's `custom` and `default` lists, but only while it still has the shipped value.
3. Siblings: steps 1 and 2 (6a11776, a9a04a3) change shipped bindings with that helper. Step 3 (df3423e) adds a binding and gives the same reason ("Xfce copies the defaults into the user's own list at first login").
4. Places this patch changes: one property line in `xfce4-keyboard-shortcuts.xml`; step 4 and the step counter (3 to 4) in `update-xfce-config`.

Duplication count (C3.7):
- `reset_xfcommand_if_default` calls: 3 on base, 4 on head (one call per migrated default, as in steps 1 and 2). The style checker's `same-stmt` WARN is this fourth call of the repository's own helper. There's nothing to fold.
- `UPDATE_CONFIG_DONE=` assignments: 1 on base, 1 on head.
- No new loop, condition, helper or file.

## Why this change

Both `<Primary><Alt>l` (xflock4) and `<Control><Alt>L` (xfce4-session-logout) parse to the same key, because `gtk_accelerator_parse()` lowercases it. So only one command runs, and on R4.3 it's the logout dialog (proof runs 1 and 2). Upstream libxfce4ui never had the entry. It came from Fedora's downstream keyboard-shortcuts patch, which Qubes copied in 6d5525c (2016).

- Remove the XML line: fixes new profiles.
- Add step 4 with the existing helper: fixes existing profiles, which hold their own copy (the proof's profile lists `/commands/custom/<Control><Alt>L`). A binding the user changed is left alone.

Options I rejected:
- Only the XML line. Every existing install keeps the bug. The guide's Avoid list says "A changed default without a migration step or a note on existing users".
- Pointing `<Control><Alt>L` at `xflock4`. That keeps two entries for one key, which neither upstream nor Fedora has.
- Rewording the step comment ("logged out" where the key opened the logout dialog). This is wording only, and the key's command is the logout command. A comment change would change the tree and need a new end-to-end run for nothing.

## Tests and size

- The repository has no unit tests and no lint job (guide: "Test: none"). CI builds and installs the package. GitLab pipeline 3192441411 (ref `pr-39`, 13 Dec) passed all 23 jobs on tree 838f32e1 (checked this lane through the public GitLab API, 16 Dec 06:18 UTC). So there's no test commit to split out, and the PR stays one commit.
- `git diff --shortstat origin/main`: 2 files changed, 5 insertions(+), 2 deletions(-), the same before and after this lane.
- `sh -n update-xfce-config`: clean. `shellcheck -e SC1117`: 6 findings on base and 6 on head, none from this change.
- End-to-end proof: tracker `proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/` (permalink at 41542be). Its test build came from commit 2649e04, whose tree is 838f32e1 (w2 logs/tree-check.txt). The tree here is the same, so the proof holds and isn't redone.

## Decision

`pr-revision`: one commit `a5444463`, tree `838f32e1`, written in this lane. The body is new from prose_writer.py, and the title is kept. The shape round on this tree decides; a `shrink` sends it back to a rewrite.
