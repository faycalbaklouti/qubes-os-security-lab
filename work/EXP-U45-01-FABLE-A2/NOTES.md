# EXP-U45-01-FABLE-A2 lane notes

Model: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 unavailable at start, see family.note on aws2). Continues EXP-U45-01-FABLE, stranded on lanes4 since about 19:59 UTC.

- skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T22:06:15Z
- guide read: qubes-ansible (references/repos/qubes-ansible.md and families/management.md) 2026-12-15T22:06:15Z
- WORKING: EXP-U45-01-FABLE - intake (2026-12-15T22:06:15Z)

## Intake (2026-12-15T22:06:15Z)
- Inherited from EXP-U45-01-FABLE (copied to from-EXP-U45-01-FABLE/): PLAN.md, FACTS.md, SHAPE-CONTEXT.md, the exported patch, commit message, PR title and a PR body that predates the round-6 answers. Council records: COUNCIL/EXP-U45-01-FABLE rounds 1-6 (round 5 shape: clean on tree 556e3130; round 6 prose draft: 9 blocking points, answered in its RESPONSES.md, not applied).
- Lost with the unreachable hosts: every end-to-end and test log the old FACTS.md cites (arms.log, setup.log, fail.log, tests.log, mustkeep.log, newqubesd.log). The proof is run again.
- Patch rebuilt on aws2 from the exported patch onto upstream main 81a852b5 (main unchanged, fetched 20:54 UTC): commit 4812a535, tree 556e3130667b8ff311649dbd40667568057969b7, identical to the shape-reviewed tree. Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers.
- Read in full on the patched tree: QubesPlayExecutor.__init__, _start_mgmt_disp_vm(), run(). Exit-stack order on exit: tar unlink, rmtree, policy removal, log line, kill(), so policy removal still runs before kill() (check_tag() needs the DispVM for management-qube callers). git grep on the branch: no use of dispvm_mgmt_name or _dispvm_initially_running left.
- Owner note (C1.2): Owner: QubesPlayExecutor (_start_mgmt_disp_vm() holds the only name lookup, run() owns the DispVM's lifetime). Helpers reused: DISPVM_NAME_MAXLEN, add_new_vm() with the target's management_dispvm and label, contextlib.ExitStack (already used in tests/qubes/test_module_dom0_update_units.py), secrets.token_hex as in QubesOS/qubes-mgmt-salt#50. Sibling: qubesctl in qubes-mgmt-salt (same fix in #50). Places changed: _start_mgmt_disp_vm(), run(), __init__, the removed property, collect_result input, two tests.
- Duplication counts base -> head (from SHAPE-CONTEXT.md, re-checked with git grep): building the disp-mgmt- name 1 -> 1; app.domains.get(<management name>) 1 -> 0; dispvm.kill() 1 -> 1; _remove_rpc_policies() calls 1 -> 1; shutil.rmtree(self.temp_dir) 1 -> 1.
- Duplicate search (2026-12-15T22:06:15Z): tracker docs/submissions.md (21:47 UTC) has only qubes-issues#11412 and qubes-mgmt-salt#50 (qubesctl); JUDGE-QUEUE has no EXP-U45-01-FABLE item (only the finder's EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr, held); RESUBMIT-20261214/ACTIONS.md has nothing on qubes-ansible; GitHub search repo:QubesOS/qubes-ansible disp-mgmt finds only #15 (the strategy's original PR, closed); the PR list page shows 59 PRs, newest #59 (merged 6 Nov), none on this. The API list call hit the anonymous rate limit. Snapshot 21:43 UTC: #11412 last updated 14 Dec 14:59, qubes-mgmt-salt#50 14 Dec 04:28.
- qubesd and failed starts (source, qubes-core-admin): v4.3.53 DispVM.start() calls cleanup() on failure, and cleanup() skips an auto_cleanup DispVM that never ran; v4.3.55 (3b2dcc1b, "Skip cleanup of named disposables") deletes it.

## Resume on aws2, attempt 4 (session on claude-fable-5-1, PI_MODEL; writer gate: Fable 5.2 unavailable, Fable 5.1 answered) 2026-12-16T19:14:15Z
- skills loaded: qubes-submission-council, qubes-description-quality (full), qubes-code-quality (C4, C5, C6, C8), clear-human-communication (sections 2 and 7) 2026-12-16T19:14:15Z
- guide read: qubes-ansible (references/repos/qubes-ansible.md) 2026-12-16T19:14:15Z
- State found: the e2e run of 15 Dec on perf3bm is complete (logs intact under /root/e2e/U45A2/logs, copied to logs/perf3bm-run/ here); perf3bm restored and LOCK free since 2026-12-16T07:51:20Z (attempt 3). The aws lane dir lost its logs/ copy (all files re-stamped 16:54 UTC), so the copy was taken again from perf3bm.
- Council: round 1 (plan) answered; round 2 (prose) blocked with 14 points, never answered (attempt 2 was killed at 23:56 UTC while reading them). MAX_ROUND is 3, so round 3 is the last and must be clean.
- WORKING: EXP-U45-01-FABLE - texts and proof (2026-12-16T19:14:15Z)


## Attempt 4 continued on anthropic/claude-opus-5-5 (refusal fallback: claude-fable-5-1 declined at about 2026-12-16T19:22Z while the proof folder was being built) 2026-12-16T19:28:08Z
- skills loaded: qubes-submission-council, qubes-description-quality (full), qubes-code-quality (C4, C5, C8), clear-human-communication (sections 2 and 7) 2026-12-16T19:28:08Z
- guide read: qubes-ansible (references/repos/qubes-ansible.md) 2026-12-16T19:28:08Z
- State found: branch fix/unique-mgmt-dispvm split by the Fable 5.1 turn into fix 22ddad8a (tree 4fe7da51) and tests b95c8ffa (tree 556e3130, the shape-reviewed tree); bundle and two patches in work/out on aws2; proof folder half built.
- WORKING: EXP-U45-01-FABLE-A2 - proof folder, texts, council round 3 (2026-12-16T19:28:08Z)

## Done (2026-12-16T20:03:32Z, anthropic/claude-opus-5-5)
- Council round 3 (prose, GPT 6.3 Astra cut and reader test) clean at 19:58 UTC; cuts applied with four rewordings and one restored fact (round-3/RESPONSES.md). Commit messages rewrapped; commits rebuilt on the same trees: fix cc211e60752f9701fb595ec9c7712c4b2798326e, tests ada8572d78459716347e59e2013125a7e2b2f060 (tree 556e3130).
- Deliverables on the lab host: texts/, out/ (bundle and patches), proof-for-publish/QubesOS__qubes-ansible__unique-mgmt-dispvm/ (82 files, README 0 FAIL), FACTS.md, SUMMARY.md; stale drafts in superseded/. Queue item JUDGE-QUEUE/items/EXP-U45-01-FABLE-A2.json (new-pr).
- Correction recorded: QubesOS/qubes-mgmt-salt#50 keeps the fixed name and fails when it is taken; no "same scheme" claim in the PR.

## Hold answer: code written again (attempt 5, 2026-12-16T20:15:25Z, anthropic/claude-opus-5-5, PI_MODEL)
- skills loaded: qubes-code-quality (full), qubes-description-quality, clear-human-communication 2026-12-16T20:15:25Z
- guide read: qubes-ansible (references/repos/qubes-ansible.md) 2026-12-16T20:15:25Z
- WORKING: EXP-U45-01-FABLE-A2 - rewrite of fix and tests in a fresh worktree from 81a852b5 (2026-12-16T20:15:25Z)
- Done 2026-12-16T20:26:58Z: code written again (825bc805, 23a74686; trees 4fe7da51, 556e3130), per-commit checks pass, shape round EXP-U45-01-FABLE-A2-CODE 1 clean (ship), body reverted to round-3 text plus one security-grounds clause, proof folder and item updated; see DECISION.md.
