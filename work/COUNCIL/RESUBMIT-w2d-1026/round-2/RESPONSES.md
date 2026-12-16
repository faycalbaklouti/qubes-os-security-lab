# Responses, round 2 (patch), QubesOS/qubes-core-admin#1026

Author: Claude Fable 5.2. Result of the round: blocking, 1 point (GPT 6.3 Astra); Gemini 4 Neon and Claude Opus
5.5: ready after the non-blocking changes. All three chose (a), keep the test.

Reviewed: `21367b5f` (policy) and `9e4bbd4a` (test), tree `371341fc`. After this round: `e0c455bb` (policy, same
three lines, new message) and `40d5aff1` (test), tree `5adf741151a9fb1be858a96f92f698c48936e01a`.

`git diff --shortstat` against `main` `a9419362`: before the round 2 files, +37 (policy +3, test +34); after it
2 files, +29 (policy +3, test +26). The revision shrank.

Outcomes: (a) fixed in the code that owns it, no new branch; (c) its own tracker item; (d) rejected.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1 (blocking) the new test is a third copy of the directory setup and the file name lookup; the sibling module already backs up to a known file with `dd` | (a) Fixed in the test, no helper and no other test touched. It now sends the backup to `target="dd of=/var/tmp/backup-test"` and restores from `source="dd if=/var/tmp/backup-test"`. That is the pair `test_110_send_to_vm_command` in `qubes/tests/integ/backup.py` uses, so I took both halves from there instead of the bare path for `source`. The `mkdir`, `ls` and decode steps are gone: 26 lines instead of 34. `style-check --kind shape` no longer warns (`test-copy` is gone). The final file ran with the stock package, the rebuilt one and the stock one again: fail, pass, fail (`lab-private-r2/26-integ-r2-*.log`; the file there has the commit's sha256 `74571784...`). |
| N1 policy owner and scope: keep | Kept. The policy commit's diff is unchanged. |
| N2 keep disposable creation, notes writes and tag reads out | Kept out. They are in `tracker-note-paranoid-restore-gaps.md`. |
| N3 keep the fixture, the selective backup, the removal, `ignore_missing` and both assertions | Kept. |
| N4 keep policy first, test second | Kept. |
| N5 commit 1: simplify the first sentence | (a) Now: "A paranoid mode restore fails and restores nothing if a qube's template is missing from both the backup and the system, even with --ignore-missing or --skip-broken." |
| N6 commit 1: "It does so before ..." | (a) Rewritten with the subject named: "For such a qube the restore reads the global property default_template, or default_dispvm for a disposable, before it looks at those options. The policy refuses that read to the restore disposable." I didn't take the proposed "The policy denies this request before either option takes effect": the order that matters is in the client (it reads first, then looks at the options), and the sentence keeps that. |
| N7 commit 1: "only name qubes it can already list" says too much | (a) Taken almost as proposed: "The restore disposable can already list every qube. The two reads tell it which of them, if any, are the defaults." |
| N8 commit 2: optional verb in the subject; the body should name the expected result | Subject kept: marmarek's own commit for this test module is "tests: paranoid backup restore" (`117724a7`). Body (a): it now ends "Check that it gets the default template and its private volume back." |
| N9 issue lines; correct our issue comment in place | Issue lines kept (`Fixes QubesOS/qubes-issues#8481` on the policy commit, the bare reference on the test commit). Our comment on the issue is issuecomment-7659648635; nobody has answered or quoted it. It lists the rules of the first version, so `push.md` asks the judge to edit it in place with the push. |
| N10 "the daemon logged no error" is wrong: each refused probe call logged an error about the policy agent, on both packages | (a) Correct, and my sentence was wrong. `live-summary.md` now says what the logs show: no policy file error; every refused call is followed by a traceback "error calling qrexec-policy-agent in dom0", with every package, because the test system has no desktop session and so no policy agent. New direct evidence: `qubes-policy-lint` exits 0 on the rebuilt package's policy file and exits 1 on a file with a deliberate mistake (`lab-private-r2/26-r2-policy-journal.log`). |
| N11 keep the limits in the evidence: the `test_000_basic_backup` timeout, the stock run without a result, the unset default disposable template | Kept: the first run's logs stay in the proof folder under `integ-earlier/` and `live/`. The limit about the unset `default_dispvm` is now closed by a second run, see Opus N5. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| N1 the comment sits above the wrong call | (a) Moved to the line above `self.make_backup(...)`. |
| N2 the same qube is looked up three times | (a) `vm = self.app.domains[vm_name]` once after `create_backup_vms()`, used in the three calls, and `del vms, vm` in the `finally`. |
| N3 commit 2: "remove both" is wrong and the check is missing | (a) Body now: "Back up one qube without its template, remove the test qubes, and restore it in paranoid mode with --ignore-missing. Check that it gets the default template and its private volume back." |
| N4 commit 1 anaphora; the S11 warnings are false positives | (a) See GPT N6. `style-check --kind commit-msg`: commit 1 has no WARN now. Commit 2 has one, `S11` on `--ignore-missing`: the two hyphens belong to the option name, so the text stays. |
| N5 the `default_dispvm` rule was only tested where none is set; run case 4 with one set, and say that named disposables are still not restored | Done, in the private test system with `default_dispvm` set to `default-dvm` for the run (`lab-private-r2/26d-*.log`). Backup: a named disposable whose disposable template is missing, and an ordinary qube. Stock: exit 1 with `--ignore-missing` and with `--skip-broken`, "Failed to access 'default_dispvm' property", nothing restored, the refusal is in the journal. Rebuilt: exit 0 with both options and the ordinary qube is restored with its data. The named disposable is not restored: with `--ignore-missing` the client gets `default-dvm` and its `admin.vm.Create.DispVM` call is refused ("Error restoring VM ..., skipping", as the critic predicted); with `--skip-broken` it is skipped as broken. Stock again: exit 1 as before. FACTS.md has the limit for the PR text: named disposables are still not restored in paranoid mode. |
| N6 the PR text must cover 4.3 | In FACTS.md: 4.3 is affected (the run is on 4.3.53; `release4.3` at 4.3.55 has neither rule), and only the policy commit cherry-picks onto `release4.3` (`cherry-pick-4.3.log`: the policy commit applies, the test commit conflicts, because `restore_backup()` there doesn't forward options). |
| N7 record why there are two commits | In DECISION.md and the lane note: the policy commit has to cherry-pick alone onto `release4.3`; the repository has `tests:` commits beside fixes (80 of its last 500 commits), and marmarek's policy and test for this feature are two commits (`e7332053`, `117724a7`). |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| N1 commit 1 tells the steps out of order and states the failure too broadly | (a) Rewritten in order: what the user sees, including "even with --ignore-missing or --skip-broken"; then the read, when it happens and who refuses it. |
| N2 pro-verb, and "both properties" without an antecedent | (a) The two properties are named where they first appear ("the global property default_template, or default_dispvm for a disposable"). |
| N3 the S11 warnings are false positives; say so in the note | Done, see Opus N4. |
| N4 the fixture creates six qubes to back up one; acceptable, or create only two | Kept the fixture (C4.3: the module's existing fixture; all three critics accept it). The cost is one more paranoid restore per template on openQA with the fixture's six qubes, as `test_000` and `test_010` have. I state no size: the two figures the critics gave differ and I didn't measure it. |
| N5 the test covers `default_template` only; say accurately what proves `default_dispvm` | FACTS.md says it that way: the integration test covers `default_template`; `default_dispvm` is shown by the live runs (the probe call, and the named-disposable backup with both options on a system with a default disposable template, Opus N5). No second restore in the test. |
| N6 one sentence for the remaining `test-copy` warning | No longer needed: the warning is gone with B1. |

## Checks after the changes

- `black`, `pylint` and `mypy` exit 0 on `main` and on `40d5aff1`; the four test modules pass the same on both
  (`checks-main-a9419362.log`, `checks-pr1026-40d5aff1.log`).
- I read `TC_00_RestoreInDispVM` in full after the last edit (the three tests and `restore_backup()`), and
  `test_110_send_to_vm_command` in the sibling module.
- `style-check --kind shape`: no FAIL, no WARN. Commit messages: no FAIL; one WARN on commit 2 (the option name).
