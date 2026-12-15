# JQ-11412-CLARITY: attacker and boundary up front in qubes-issues#11412 and qubes-mgmt-salt#50

Both items were edited in place twice on 2026-12-14 and verified by API re-fetch after each edit. Revision 1 (issue 04:22:59Z, PR 04:23:32Z) put the attacker and the boundary into the issue title and both leads. Revision 2 (issue 04:28:18Z, PR 04:28:45Z) made the first lines say on what grounds this is a security issue, after the user's rule of 14 Dec 04:17Z (last section). Clarity judge on anthropic claude-opus-5-5 (reasoning max); I wrote neither original text (rule 6b). No comments, no Matrix posts, no subagents.

## Why

The user read #11412 and asked: "isnt creating qubes with name disp- reserved? since only dom0 can create qubes, what security impact or boundaries are crossed?" The old issue title named the mechanism (an existing disp-mgmt-<target> qube) but not the attacker, and both leads named the untrusted backup only in their third sentence, so a maintainer could ask the same question.

## Judgement

A maintainer needs to see first who the attacker is (a qube restored from an untrusted backup with `qvm-backup-restore --paranoid-mode`) and what it gains across which boundary (root in an existing qube that was never in the backup, on the next qubesctl run for that qube). The second sentence answers the naming question: Qubes doesn't reserve the name, so the backup picks it. The rest of both items (steps, traces, tables, caveats, proof links) was already clear and stays byte-identical. The PR title describes the change and stays as it is.

Pre-edit check, re-read right before each PATCH: both items unchanged since posting (issue updated_at 03:55:09Z, our own link edit by JQ-EXP-U17-REV2; PR updated_at 03:54:57Z, its creation), no comments, reviews or review comments, and the only timeline cross-references are between the two items. Nothing a human quoted.

Fact checks for the two new claims:

- "a name Qubes doesn't reserve": validate_name in QubesOS/qubes-core-admin main e4f81ba169 (committed 2026-12-14T03:30:13Z) refuses only non-strings, names over 31 characters, a leading digit, underscore, dot or hyphen, other illegal characters, Domain-0/Dom0, none/default and a -dm suffix; nothing about disp. The live proof restored a qube named disp-mgmt-e2e-u17r2-victim with --paranoid-mode.
- "the mode meant for backups you don't trust": qvm-backup-restore(1) in qubes-core-admin-client says --paranoid-mode will "Isolate restore process in a DisposableVM, defend against potentially compromised backup."

## Revision 1: QubesOS/qubes-issues#11412

https://github.com/QubesOS/qubes-issues/issues/11412

Old title:

> qubesctl uses an existing disp-mgmt-<target> qube as its management DispVM [sec:mid]

New title:

> qubesctl: a qube named disp-mgmt-<target> from an untrusted backup gets root in <target> [sec:mid]

Old Brief summary (only paragraph changed):

> qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for that target. It doesn't check what that qube is: it adds qrexec rules that let the qube call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it. A backup restored with `qvm-backup-restore --paranoid-mode` can bring such a qube, so the next qubesctl run for that target runs code from that untrusted backup as root in the target.

New Brief summary:

> A qube restored with `qvm-backup-restore --paranoid-mode`, the mode meant for backups you don't trust, can get root in an existing qube that wasn't in the backup. The backup only has to name that qube `disp-mgmt-<target>`, a name Qubes doesn't reserve. qubesctl uses any existing qube with that name as the management DispVM for that target and doesn't check what the qube is. It adds qrexec rules that let the qube call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it. So the next qubesctl run for that target runs code from the untrusted backup as root in the target.

## Revision 1: QubesOS/qubes-mgmt-salt#50

https://github.com/QubesOS/qubes-mgmt-salt/pull/50

Title (unchanged):

> Always create a new management DispVM [sec:mid]

Old first paragraph (only paragraph changed):

> qubesctl uses any existing qube named `disp-mgmt-<target>` as its management DispVM. It doesn't check what that qube is: it adds qrexec rules that let the qube run `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it. A qube with that name can come from a backup restored with `qvm-backup-restore --paranoid-mode`, the mode meant for backups you don't trust. The next qubesctl run for that target then runs the restored qube's code as root in the target.

New first paragraph:

> A qube restored with `qvm-backup-restore --paranoid-mode`, the mode meant for backups you don't trust, can get root in an existing qube that wasn't in the backup. The backup only has to name that qube `disp-mgmt-<target>`, a name Qubes doesn't reserve. qubesctl uses any existing qube with that name as its management DispVM and doesn't check what it is. It adds qrexec rules that let the qube run `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it. So the next qubesctl run for that target runs the restored qube's code as root in the target.

## API re-fetch after revision 1

Re-fetched 2026-12-14T04:24:46Z through the REST API as faycalbaklouti.

| Item | HTTP | updated_at | Title as intended | New lead live | Body equals expected | Rest byte-identical (old lead swapped back gives the original) | Last line | Comments since posting | Body length |
|---|---|---|---|---|---|---|---|---|---|
| qubes-issues#11412 | 200 | 2026-12-14T04:22:59Z | yes (new) | yes | yes | yes | Written with AI assistance. | 0 comments | 2340 |
| qubes-mgmt-salt#50 | 200 | 2026-12-14T04:23:32Z | yes (unchanged) | yes | yes | yes | Written with AI assistance. | 0 comments, 0 reviews, 0 review comments | 51581 |

Logged in /tmp/opencode/completion-20261212/ACTIONS.md at 2026-12-14 04:23 UTC (one line per item).

Files here: bodies/ holds both bodies and titles before and after the edit (byte-exact copies of the API values).

Lane dir host boot_id: 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725

## Revision 2: security grounds in the first lines (issue 2026-12-14T04:28:18Z, PR 2026-12-14T04:28:45Z)

Why: the user's standing rule of 14 Dec 04:17Z, about this case: "Always clarify under what grounds you're labeling things as a security issue ... from the issue description alone, it wasnt clear why, such information is highly helpful to reviewing by the maintainers". The rule was already in both AGENTS.md files (title suffix rule, kind `sec`) and in CLARITY-RULES.md step 2, so I left those files alone.

Judgement: the first paragraph of each item is now the grounds statement in three plain sentences. They name the attacker (whoever prepared a backup restored with `--paranoid-mode`, the mode for backups you don't trust) and what they control (each restored qube's name and private volume). They also name the precondition and the boundary: the next qubesctl run for `<target>` gives a qube named `disp-mgmt-<target>` root in `<target>`, an existing qube that was never in the backup, and Qubes doesn't reserve that name. Last, they say what was shown (live on Qubes OS 4.3.2, before and after the fix). The mechanism sentences (qubesctl reuses the qube, grants it `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target and copies the pillar into it) moved unchanged into a second paragraph. The old closing sentence ("So the next qubesctl run ... as root in the target") was dropped because the grounds paragraph now says it. Titles unchanged (the #11412 title from revision 1 already hints at the grounds). Pre-edit check right before each PATCH: both items still exactly at revision 1, with no comments, reviews or review comments.

### QubesOS/qubes-issues#11412, Brief summary

Before (revision 1):

> A qube restored with `qvm-backup-restore --paranoid-mode`, the mode meant for backups you don't trust, can get root in an existing qube that wasn't in the backup. The backup only has to name that qube `disp-mgmt-<target>`, a name Qubes doesn't reserve. qubesctl uses any existing qube with that name as the management DispVM for that target and doesn't check what the qube is. It adds qrexec rules that let the qube call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it. So the next qubesctl run for that target runs code from the untrusted backup as root in the target.

After (revision 2):

> The attacker is whoever prepared a backup you restore with `qvm-backup-restore --paranoid-mode`, the mode for backups you don't trust, and they control each restored qube's name and private volume. If they name one `disp-mgmt-<target>` (Qubes doesn't reserve that name), the next qubesctl run for `<target>` gives that qube root in `<target>`, an existing qube that was never in the backup. A live test on Qubes OS 4.3.2 showed this before the fix in QubesOS/qubes-mgmt-salt#50 and not after it.
>
> qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for that target and doesn't check what the qube is. It adds qrexec rules that let the qube call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it.

### QubesOS/qubes-mgmt-salt#50, opening

Before (revision 1):

> A qube restored with `qvm-backup-restore --paranoid-mode`, the mode meant for backups you don't trust, can get root in an existing qube that wasn't in the backup. The backup only has to name that qube `disp-mgmt-<target>`, a name Qubes doesn't reserve. qubesctl uses any existing qube with that name as its management DispVM and doesn't check what it is. It adds qrexec rules that let the qube run `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it. So the next qubesctl run for that target runs the restored qube's code as root in the target.

After (revision 2):

> The attacker is whoever prepared a backup you restore with `qvm-backup-restore --paranoid-mode`, the mode for backups you don't trust, and they control each restored qube's name and private volume. If they name one `disp-mgmt-<target>` (Qubes doesn't reserve that name), the next qubesctl run for `<target>` gives that qube root in `<target>`, an existing qube that was never in the backup. The Tested section below shows this live on Qubes OS 4.3.2, before and after this change.
>
> qubesctl uses any existing qube named `disp-mgmt-<target>` as its management DispVM and doesn't check what it is. It adds qrexec rules that let the qube run `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it.

### API re-fetch after revision 2

Re-fetched 2026-12-14T04:29:32Z through the REST API as faycalbaklouti.

| Item | HTTP | updated_at | Title as intended | Grounds lead live | Body equals expected | Rest byte-identical to the original post (original lead swapped back) | Last line | Comments since posting | Body length |
|---|---|---|---|---|---|---|---|---|---|
| qubes-issues#11412 | 200 | 2026-12-14T04:28:18Z | yes (revision 1 title) | yes | yes | yes | Written with AI assistance. | 0 comments | 2496 |
| qubes-mgmt-salt#50 | 200 | 2026-12-14T04:28:45Z | yes (unchanged) | yes | yes | yes | Written with AI assistance. | 0 comments, 0 reviews, 0 review comments | 51728 |

Logged in /tmp/opencode/completion-20261212/ACTIONS.md at 2026-12-14 04:28 UTC (one line per item). bodies/issue-11412.after2.md and bodies/pr-50.after2.md hold the bodies as live after revision 2 (titles unchanged since revision 1).
