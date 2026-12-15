# QubesOS/qubes-core-admin#1026: decision

Decision: **rewrite, smaller.** Keep only the two rules that fix the reported failure (the restore aborts when a
template is missing). Drop the DispVM creation, notes and `tag.Get` rules from the PR. After the plan round, add
the integration test its three critics asked for, as a second commit.

Written by Claude Fable 5.2 (`anthropic/claude-fable-5-2`), 14 Dec 2026. Updated by Claude Opus 5.5
(`anthropic/claude-opus-5-5`) on 15 Dec 2026: the two maintainer threads named below were closed on 14 Dec, and the
reporter's own list of rules is now under the table. The decision stands; see the last section.

## State read on 14 Dec 2026, 13:55-14:30 UTC (read again at 17:08 and 19:13 UTC: unchanged)

| | |
|---|---|
| PR | open, not draft, title "policy: allow missing RPCs used by paranoid backup restore [bug:mid]" |
| Head / base | `08850ae9` on `d6f47cb4`; `main` was `54618967` then and is `a9419362` now (checked again 19:26 UTC); `git merge-tree` with `main` is clean |
| Size | 1 commit, 1 file, +7 (`qubes-rpc-policy/85-admin-backup-restore.policy`) |
| Tree | `f3866b570957aee623ce1bec375e0903e87be05a` |
| Reviews, comments by people | none on the PR (one codecov bot comment, 12 Dec 21:15 UTC) |
| CI | pipeline success, code-signing success, maintainer-tag pending |
| Linked issue | QubesOS/qubes-issues#8481 (`P: major`, assigned to us, label `pr submitted`) |

Two threads outside the PR bear on it:

- QubesOS/qubes-issues#11414 (ours, about a restored qube's `default_dispvm`), marmarek, 14 Dec 10:59 UTC:
  "Is it really? @HW42 do you have some opinion on this? I'd say currently it works as intended."
- QubesOS/qubes-core-admin#1033 (ours), ben-grande, 14 Dec 13:46 UTC: "I don't think this analysis is correct. A
  disposable template private volume shouldn't hold any secrets ... These are just some ideas, wait for Marek's
  input." The body of #1033 says about this PR: "I'll limit it in #1026 the same way before it can be merged."

Both threads ended the same day. At 19:27 and 19:28 UTC we closed QubesOS/qubes-issues#11414 as not planned and
QubesOS/qubes-core-admin#1033 unmerged, because the expected behaviour in #11414 was our own assumption. So
marmarek's answer stands: a restored qube may point at an existing disposable template. That question no longer
decides anything about `admin.vm.Create.DispVM`; the table below does.

## What the problem needs

The report (QubesOS/qubes-issues#8481) is that a paranoid mode restore fails because the policy refuses calls the
restore makes. On Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53 and client 4.3.36, one such failure is left: when
a qube's template is in neither the backup nor the system, `restore_info_verify()` reads the global
`default_template` (`default_dispvm` for a disposable) before it looks at `--ignore-missing` or `--skip-broken`
(`qubesadmin/backup/restore.py:1716-1720` on client `main` `9bd168a0`, the same code in 4.3.36). The policy
refuses `admin.property.Get`, the client raises, and the whole restore exits 1 with nothing restored. The reporter
hit exactly this ("without adding the line allowing that it exited with error code 1 and would not restore").

Maintainer-view note (C1.2, CG1):

1. Owner: `qubes-rpc-policy/85-admin-backup-restore.policy`. It is the allow-list for the restore disposable and
   already lists the reads `restore_info_verify()` makes on other qubes
   (`admin.vm.property.Get +provides_network`, `+template_for_dispvms`).
2. Existing form: one rule line per call, aligned like its neighbours, under a `##` comment for the block.
3. Siblings: marmarek's `86c3b760` added one rule (`ImportWithSize`); `1b1e456b` (#959) added the three
   `CreateInPool.*` rules for `--pool`. Each commit covers one call family.
4. Places this patch changes: that file, one block.

## Rule by rule

| Rule in the PR today | Needed for the reported failure? | Decision |
|---|---|---|
| `admin.property.Get +default_template` on dom0 | Yes. Reported in the issue, reproduced on 4.3.2: the whole restore aborts | keep |
| `admin.property.Get +default_dispvm` on dom0 | Yes, the other branch of the same `if`: same abort when the qube with the missing template is a disposable. Shown live on a system with and without a default disposable template: the stock package exits 1 and restores nothing, also the ordinary qubes in the same backup | keep |
| `admin.vm.Create.DispVM`, `admin.vm.CreateInPool.DispVM` | No. Named disposables are skipped with an error and the restore goes on. Not in the reporter's list (below), and nobody else reported it | drop; tracker note |
| `admin.vm.notes.Set` | No. Notes are lost, the restore goes on. Found by our own test, not reported by a user | drop; tracker note |
| `admin.vm.tag.Get` | No. The client calls it only after a failed `tag.Set`, and since 4.3.36 (`c619222`) and 4.4.3 (`5856be34fb`) it no longer sets the protected tags that failed. The stock 4.3.2 run made no such call | drop; mentioned in the tracker note |

The reporter's own list (issue comment of 9 Sep 2023) has four rules. `admin.vm.tag.Get` is in the table.
`admin.property.Get +default_template` to dom0 is kept; the same rule with destination `@anyvm` isn't needed,
because the call goes to dom0 (every refused `admin.property.Get` in the 4.3.2 runs was logged as `-> dom0`). `admin.vm.volume.Resize`
isn't needed either: client 4.3.36 imports volumes with `admin.vm.volume.Import` or `ImportWithSize`
(`qubesadmin/backup/restore.py:1935-1937`), which the file allows since `e7332053` and `86c3b760`, and no 4.3.2
run logged a refused `volume.Resize`.

The three dropped items are non-security findings from our own testing. Under the standing rules they stay in
the tracker (`tracker-note-paranoid-restore-gaps.md`) and are not sent.

## Why not keep the PR as it is

- It fixes four different things in one commit (C1.5), and three of them are not what the issue reports (C0.2).
- A reviewer of this policy file has to think about every rule it grants; the two rules the reported failure
  needs are a one-minute review.
- The commit message has 17 body lines and the `Co-authored-by: sisyphus-dev-ai` trailer.

## Must keep working (checked before and after)

- A paranoid mode restore of a backup whose templates exist (no default lookup).
- A normal restore in dom0.
- For the restore disposable nothing else changes. The calls already allowed on other qubes stay allowed
  (`admin.vm.List`, reading `provides_network` and `template_for_dispvms`). These stay refused: any other global
  property (`default_netvm`, `clockvm`), `admin.vm.Create.DispVM`, `admin.vm.notes.Set`, and reading other
  properties of a qube that is not being restored.
- The policy file loads (no parser error in `qrexec-policy-daemon`).

## Size

`git diff --shortstat`, PR today (`d6f47cb4..08850ae9`): 1 file, +7.
Revision (`a9419362..40d5aff1`, tree `5adf741151a9fb1be858a96f92f698c48936e01a`): 2 files, +29. The policy
change is +3 (was +7), in commit `e0c455bb` (tree `956c7c5b`). The other +26 is the integration test that all
three critics of the plan asked for, in its own commit `40d5aff1`. The policy file is the part of the PR that
shrank; the test is new because the plan round asked for it (marmarek, #859: "write such test first, to see the
failure and only then fix it").

After patch round 2 the revision went from +37 to +29: see the next section.

## The test, and what patch round 2 changed

The first form of the test (`9e4bbd4a`, 34 lines) put the backup into a directory and looked its file name up,
as `test_000_basic_backup` and `test_010_restore_to_pool` do. `style-check --kind shape` warned that ten of its
lines were then written three times in the file, and GPT 6.3 Astra made that a blocking point. The fix is in the
test and touches nothing else: it sends the backup to a command, `target="dd of=/var/tmp/backup-test"`, and
restores from `source="dd if=/var/tmp/backup-test"`. That pair is what `test_110_send_to_vm_command` in
`qubes/tests/integ/backup.py` uses. The `mkdir`, `ls` and decode steps are gone, the test has 26 lines, and the
shape check no longer warns. No helper was added and no existing test was rewritten.

The final file ran in the private test system with the stock package, the rebuilt one and the stock one again:
fail ("Failed to access 'default_template' property"), pass, fail (`live-summary.md`).

## Two commits

The policy commit and the `tests:` commit are separate because only the policy commit cherry-picks onto
`release4.3`: the test needs the option forwarding that #959 added to this module's `restore_backup()`
(`cherry-pick-4.3.log`). The repository's history has this form: 80 of its last 500 commits by people are
`tests:` commits beside a fix, and marmarek's policy for this feature and its test are two commits (`e7332053`
"Add policy for paranoid mode backup restore", `117724a7` "tests: paranoid backup restore"). Each commit passes
CI's lint and unit tests on its own; the policy commit changes no Python file.

## Who wrote what

The PR's commit was opened on 12 Dec by the session that ran the backup fixes; I found no record of which model
wrote it (ACTIONS.md line 409 names no lane, and the session's directory on the lab host,
`runs/backup-fixes-20261212`, holds proofs and drafts only). The revision (policy lines, comment, test, both commit
messages) is written by Claude Fable 5.2 in this lane. The two kept rule lines are character for character the
PR's, because a rule in this file has one form.

## Duplicate check

Anonymous GitHub search of 14 Dec 20:17 UTC (`duplicate-check.txt`): in qubes-core-admin and
qubes-core-admin-client, #1026 is the only pull request that mentions #8481. This item revises that PR; it opens
nothing new.

## not_before

No person has reviewed or commented on the PR (read again 14 Dec 19:13 UTC and 15 Dec 10:42 UTC). The last
comment by another person on the issue is from December 2023. `not_before` is empty: the item can go out when the
judge has checked it.

## Update of 15 Dec 2026 (Claude Opus 5.5)

- Live state read at 10:42 UTC: the PR is open with head `08850ae9` and has no review or comment by a person.
  QubesOS/qubes-issues#8481 has no new comment since ours of 12 Dec.
- QubesOS/qubes-issues#11414 and QubesOS/qubes-core-admin#1033 were closed on 14 Dec at 19:27 and 19:28 UTC, after
  marmarek's comment on #11414 ("I'd say currently it works as intended"). The decision stands on its other
  ground: the reported failure is the aborted restore, and disposable creation and notes are in neither the issue
  nor the reporter's list of rules. As non-security findings from our own tests they stay a tracker note. The
  note now says that the design question is closed.
- #1033 is closed, so its body needs no edit with this push.
- `main` moved to `fb2b66d8` (one commit by ben-grande, `qubes/tests/integ/misc.py` only). The branch stays on
  `a9419362`, so the tree stays the one the council reviews. `git merge-tree` with `fb2b66d8` is clean.
- Patch round 3 of 14 Dec ended incomplete: no valid critique, because every critic hit gateway or provider
  errors between 22:13 and 22:21 UTC. Its record is kept as `round-3-incomplete-1/`. Round 3 runs again with the
  same patch files and the updated DECISION.md, PLAN.md and tracker note.
