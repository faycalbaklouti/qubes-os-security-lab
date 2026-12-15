# PLAN r23: our reply 7690041101 to marmarek on QubesOS/qubes-core-admin-linux#254

## Problem
marmarek proposed another design in three points (export the enabled repositories' keys to a keyring file; verify
with it, refuse without it, "maybe also take a lock on that file?"; remove it afterwards). Our reply of 14 Dec 06:41
UTC retells those three points back to him and lists six dnf options that the PR text also lists. The backport is an
offer ("I can open a backport PR if you want one"), not a question. Nobody has replied since.

## Options
A. Change the closing line only.
B. Say it was reworked as he suggested, give only what he left open (the file name, the lock) and the two things that
   go beyond his list (more dnf options than the two he named; a new helper with tests), then ask the backport
   question directly.
C. One line: "Reworked as you suggested; the description has the details."

## Trade-offs
C hides the two additions a reviewer should know before opening the diff. A keeps the retelling. B says each addition
in one sentence and leaves the option list to the PR text.

## What the maintainer would prefer, with evidence
- qubes-description-quality D5.2: a revision reply says what changed and where, in one or two sentences, and nothing
  the diff already shows; prs-qubes.md section 5: the replies maintainers approve have a median of 13 words.
- T4: a decision put to the reader is a direct question.
- marmarek's own review comment here is three numbered lines.

## Choice
B.

## Claims, each with the place a reader can check it (the PR text is in thread.md)
| # | Sentence (short) | Where |
|---|---|---|
| 1 | reworked as suggested, earlier commit replaced | PR: one commit, head 07d3c732; PR text: "As suggested in the review, ..." |
| 2 | the keyring is /var/lib/qubes/updates/keyring.asc; qubes-receive-updates holds a lock on it, so one transfer runs at a time | PR text, second paragraph |
| 3 | the export also honours the other dnf options that select repositories or set the release; the --releasever call in qubes-dist-upgrade gets that release's key | PR text, third paragraph ("--enablerepo, --disablerepo, --repo, --repoid, --releasever, --setopt, --setvar"; "So qubes-dist-upgrade's --releasever call (STAGE 2) gets that release's key") |
| 4 | the export is a small helper, qubes-export-repo-keys, with tests like the ones for qubes-check-reboot-required | PR text: "A small helper, qubes-export-repo-keys, picks the keys, so that part has tests"; the repository has vmupdate/tests/test_check_reboot_required.py for dom0-updates/qubes-check-reboot-required |
| 5 | on release4.3 it needs a manual merge | PR text: "On release4.3 this needs a manual merge." |

This reply describes head 07d3c732. If a later revision replaces that commit, the revision brings its own reply and
this edit is dropped; the queue item says so.

## Model record for the last line
The revision, its tests and the posted reply: lane R1-254-REWORK, Claude Opus 5.5 (292 assistant messages, no
fallback), judged by JQ-R1-254-REWORK on Claude Opus 5.5. This text: Claude Fable 5.2.

## After round 1 (answers in RESPONSES-round-1.md)
The sentence "Two things go beyond your list." is gone, and the helper has its posted reason back ("so that part
can be tested the way `qubes-check-reboot-required` is"). Claim 4 now reads: a small helper picks the keys so that
part can be tested (PR text: "A small helper, `qubes-export-repo-keys`, picks the keys, so that part has tests";
posted reply: "so it can be tested the way qubes-check-reboot-required is").
