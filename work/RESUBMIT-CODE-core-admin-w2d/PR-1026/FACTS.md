# QubesOS/qubes-core-admin#1026: facts for the text

Written by Claude Fable 5.2 on 14 Dec 2026 from the final commits, the logs in this folder and the proof folder
`proof-for-publish/QubesOS__qubes-core-admin__paranoid-restore-policy/`. One fact per line; the prose step
decides what is visible, folded or left to the proof. Updated by Claude Opus 5.5 on 15 Dec 2026: the closed
maintainer threads, the reporter's list of rules, the read times and the model table.

## The D1 list

1. Symptom: a paranoid mode restore exits with an error and restores nothing when a qube in the backup has a
   template that is neither in the backup nor on the system. `--ignore-missing` and `--skip-broken` don't help.
   The message is "qvm-backup-restore: error: Failed to access 'default_template' property", or
   `'default_dispvm'` when the qube is a named disposable.
2. Who and when: anyone who restores such a backup with `qvm-backup-restore --paranoid-mode`. One example is a
   backup of app qubes only, restored on a new installation whose templates have other names. Reported in
   QubesOS/qubes-issues#8481 for 4.1 and 4.2 (labels `affects-4.3`, `P: major`); it reproduces on Qubes OS 4.3.2.
   One missing template costs the whole restore, also the qubes whose templates exist.
3. Cause: in paranoid mode the restore runs in a disposable, and a policy file lists the Admin API calls that
   disposable may make. For a qube with a missing template the restore reads a global property to find a
   replacement, `default_template` or `default_dispvm`, before it looks at the two options. That read is not in
   the policy file, so it is refused, and the refusal ends the restore.
4. The change: two rules in `qubes-rpc-policy/85-admin-backup-restore.policy`. The restore disposable may read
   `default_template` and `default_dispvm` on dom0 (+3 lines with the comment). A second commit adds one
   integration test (+26). Two commits, 2 files, +29.
5. Why this design (only if asked):
   - The policy file owns what the restore disposable may call. It already lists the reads the same client
     function makes on other qubes (`provides_network`, `template_for_dispvms`).
   - A change in the client alone would leave installed clients broken, and `--ignore-missing` needs the name of
     the default in any case.
   - The restore disposable can already list every qube. The two reads tell it which of them, if any, are the
     defaults. Every other global property stays refused (`default_netvm` and `clockvm` were tried).
   - The first version of the PR also allowed creating disposables, writing qube notes and reading tags. They are
     dropped: the reported failure doesn't need them, and none of them is in the reporter's list of the rules
     they had to add (issue comment of 9 Sep 2023).
   - The reporter's other lines aren't needed with client 4.3.36. `admin.property.Get` goes to dom0, so their
     `@anyvm` variant adds nothing. The restore imports volumes with `Import` or `ImportWithSize`, which the file
     already allows, so `admin.vm.volume.Resize` isn't called; no run on 4.3.2 logged a refused `Resize`.
   - Two commits, because only the policy commit cherry-picks onto `release4.3`. marmarek's own policy for this
     feature and its test are two commits (`e7332053`, `117724a7`).
   - The test uses the module's own fixture, `create_backup_vms()`, as `test_000` and `test_010` do. The fixture
     creates six qubes; only `custom` goes into the backup, without its template. So openQA runs one more paranoid
     restore per tested template, with the fixture's usual setup. In the private test system the test took 311 s
     when it passed, and 283 s and 203 s when it failed (`Ran 1 test in ...` in `26-integ-r2-*.log`).
6. Verification:
   - The policy file before and after, evaluated with the qrexec policy parser for 14 calls: the two reads change
     from denied to allowed, the other 12 answers stay (`unit/policy-eval.txt`).
   - CI's commands on `main` `a9419362`, on the policy commit alone and on both commits: `black`, `pylint`
     (10.00/10) and `mypy` exit 0; the four unit test modules pass, 328 tests, on all three.
   - Live on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53, client 4.3.36): the signed stock package, then 4.3.53
     rebuilt with the three policy lines, then the stock package again. Backups made with the stock package:
     `bk-m1` (app qubes `mail` and `keep`, the template of `mail` missing at restore), `bk-m2` (named disposable
     `scan` and `keep`, the disposable template of `scan` missing), `bk-k` (`keep` only).

     | Restore, `--paranoid-mode` | Stock 4.3.53 | Rebuilt with the two rules | Stock again |
     |---|---|---|---|
     | `bk-m1` with `--ignore-missing` | exit 1, "Failed to access 'default_template' property", nothing restored | exit 0; both qubes restored, `mail` on the default template, marker file intact | exit 1, same error |
     | `bk-m1` with `--skip-broken` | exit 1, same error, nothing restored | exit 0; `keep` restored, `mail` skipped | not run |
     | `bk-m2` with `--ignore-missing` (system with a default disposable template) | exit 1, "Failed to access 'default_dispvm' property", nothing restored | exit 0; `keep` restored; `scan` not restored | exit 1, same error |
     | `bk-m2` with `--skip-broken` (same system) | exit 1, same error, nothing restored | exit 0; `keep` restored; `scan` skipped | not run |
     | `bk-k`, every template exists | exit 0, `keep` restored | exit 0, `keep` restored | not run |
     | `bk-m1`, normal restore in dom0 with `--ignore-missing` | exit 0, both restored | exit 0, both restored | not run |
     | Integration test `test_020_restore_missing_template` | fails with the reported error | passes | fails with the same error |

   - Calls from a qube tagged like the restore disposable: the two reads are refused with the stock package and
     answered with the rebuilt one; `default_netvm`, `clockvm`, another qube's `netvm` and another qube's notes
     stay refused with every package.
   - `qubes-policy-lint` exits 0 on the rebuilt package's policy file.
   - Proof folder (to be published by the judge): `proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/`,
     `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md` in the text. Its `traces.md` has the folds for the PR body (57,533 characters, so the body has
     about 8,000 characters left for everything else).
7. Limits:
   - A named disposable is still not restored in paranoid mode. With `--ignore-missing` the restore now learns
     the default disposable template, and its next call, `admin.vm.Create.DispVM`, is refused: "Error restoring
     VM scan, skipping". The rest of the backup is restored. This PR doesn't add that call.
   - 4.3 is affected. The policy commit cherry-picks onto `release4.3` (`d092db8b`) without a conflict. The test
     commit doesn't, because the test helper there doesn't pass options on to the restore.
   - The integration test covers `default_template`. `default_dispvm` is shown by the live runs only.
   - The existing test `test_000_basic_backup` didn't finish within 45 minutes on the test system, so it gives no
     result. The normal-use checks are the two last restore rows.
   - The live runs used Qubes OS as QEMU/KVM guests (KSM on at the hosts, off in dom0). Nothing in them depends
     on timing or memory.
8. References: QubesOS/qubes-issues#8481. Earlier changes to the same file: `86c3b760` (one rule) and `1b1e456b`
   (QubesOS/qubes-core-admin#959, three rules).

## State of the branch

- Final commits on `main` `a9419362d5b9acfb72f855c8037f8d7323180505`: `e0c455bb398be2dcefce10898c96d858370e5d21`
  "Allow reading default templates in paranoid mode restore" (tree `956c7c5b`) and
  `40d5aff1c14356ac15a8e92f1452461f0cebbae9` "tests: paranoid mode restore with a missing template". Final tree
  `5adf741151a9fb1be858a96f92f698c48936e01a`. They replace the PR's commit `08850ae9` (on `d6f47cb4`).
- Shape review (council round 4, 15 Dec 11:48 UTC) on that tree: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus
  5.5, all `ship`, no blocking point (`COUNCIL/RESUBMIT-w2d-1026/round-4/TREE.txt`). This fact list was checked
  against the final diff after that round.
- Title: the PR is titled "policy: allow missing RPCs used by paranoid backup restore [bug:mid]". It becomes the
  subject of the policy commit with the tag.
- `git diff --shortstat`: PR today 1 file, +7; revision 2 files, +29 (policy +3, test +26). The policy part
  shrank from +7 to +3. The test is new: all three critics of the plan asked for it.
- No review and no comment by a person on the PR (one Codecov comment, 12 Dec 21:15 UTC; read again 15 Dec
  10:42 UTC). The last comment by another person on the issue is from December 2023.
- `main` is at `fb2b66d8` on 15 Dec (one commit after `a9419362`, `qubes/tests/integ/misc.py` only). The branch
  stays on `a9419362`; `git merge-tree` with `fb2b66d8` is clean.
- The issue is labelled `P: major`. The PR title has `[bug:mid]`. The priority judge decides whether the tag
  follows the label.

## Text that the revision makes stale

- The PR body describes the seven lines of the first version.
- Our comment on QubesOS/qubes-issues#8481 (issuecomment-7659648635) lists the rules of the first version. It
  needs an edit in place. Nobody has answered or quoted it.
- The body of our QubesOS/qubes-core-admin#1033 says that #1026 adds `admin.vm.Create.DispVM` and that we'd limit
  it. We closed #1033 on 14 Dec at 19:28 UTC, and QubesOS/qubes-issues#11414 a minute earlier, after marmarek
  wrote there "I'd say currently it works as intended". A closed PR's body needs no edit.

## Not in this PR

The dropped rules are a tracker note, `tracker-note-paranoid-restore-gaps.md`: paranoid mode restore skips named
disposables and loses qube notes. Neither is a security finding and no user reported them, so nothing is sent.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | the user's report; no record of which model wrote the PR's first version on 12 Dec |
| patch | Claude Fable 5.2 (policy comment, test and both commit messages of the revision). The two rule lines are character for character those of the first version |
| verification | Claude Fable 5.2 (policy evaluation, CI commands, the live runs, the integration test runs) |
| review | GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Neon (council rounds 1 and 2, and the shape round 4); Gemini 4 Neon and Gemini 4 Carbon (round 3, where GPT 6.3 Astra and Claude Opus 5.5 gave no answer) |
| text | to be written; the body now on the PR is from the first version |
| this fact list | Claude Fable 5.2 (14 Dec); the updates of 15 Dec by Claude Opus 5.5 |

Gemini 4 Neon answered in this lane from 16:28 to 16:43 UTC on 14 Dec after a provider error. It wrote no code,
no commit message and no text for this PR. The two files it produced here, a lint log and a fetched copy of a
lab log, are not used.
