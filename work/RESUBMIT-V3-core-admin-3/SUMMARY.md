# RESUBMIT-V3-core-admin-3: five open PRs in QubesOS/qubes-core-admin brought to the 15 Dec standards

Lane on aws2, one session on 16 Dec 2026 from 03:38Z, on Claude Opus 5.5 (the writer gate moved the lane from Fable 5.2 because Fable access is constrained; family.note). The session's 195 assistant messages up to 04:52Z were all `claude-opus-5-5`, 54 through the `anthropic` route and 141 through `ai-gateway-anthropic` after a provider fallback at about 04:00Z; no other family answered. Four of the five PRs are queued for the judge; #1006 has a decision and a reviewed plan but no queue item, for the reason below. Nothing was pushed, posted or mailed. The record of each step is in `NOTES.md` and the `PR-<n>/` folders.

| PR | keep or rewrite | commits | `git diff --shortstat` against the base, PR head then this revision | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#999](https://github.com/QubesOS/qubes-core-admin/pull/999) `[sec:mid]` | keep the code, split one commit into three | d888a220 tests that pass on main, eb0875cb fix, 645f3835 tests that need the fix | +111 -14, then +111 -14 (tree 66e8a93b, same as the PR head) | CI commands on main and each commit: main's 50 failing storage tests only; unit arms 5 failed, 70 passed, 5 failed | new `proof-for-publish/QubesOS__qubes-core-admin__999-commits`, linking the live proof (tracker c4d15cec) | `RESUBMIT-V3-core-admin-3-PR-999` (pr-revision) |
| [#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) `[sec:low]` | keep the code, split into fix and tests | d70f1eb0 fix, b2fcac11 tests | +153 -5, then +153 -5 (tree 4477a14e, same as the PR head) | as above, run one at a time; unit arms 2 failed, 15 passed, 2 failed | new `proof-for-publish/QubesOS__qubes-core-admin__1042-commits`, linking the live proof (tracker 0a6f3771) | `RESUBMIT-V3-core-admin-3-PR-1042` (pr-revision) |
| [#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014) `[bug:mid]` to `[sec:low]` | reuse the earlier rework (lane RESUBMIT-CODE-core-admin-w2b), split into fix and tests; new title | 01382c70 fix, 083173d3 tests | +63 -1, then +46 -1 (tree 6481b6cf) | as above; unit arms 2 failed, 2 passed, 2 failed | new `proof-for-publish/QubesOS__qubes-core-admin__1014-r2` (live run of 14 Dec on this tree, README written again from the raw logs) | `RESUBMIT-V3-core-admin-3-PR-1014` (pr-revision) |
| [#997](https://github.com/QubesOS/qubes-core-admin/pull/997) `[feat:mid]` | rewrite: the earlier rework's four-line commit (lane RESUBMIT-CODE-core-admin-w2a) replaces the GPT-written head | e3e4525e | +7, then +4 (tree 0a3e698a) | CI commands on main and the commit: main's failing storage tests only; no unit test exists for default policy lines | new `proof-for-publish/QubesOS__qubes-core-admin__997-commits`, linking the live proof (tracker 13df56b3) | `RESUBMIT-V3-core-admin-3-PR-997` (pr-revision) |
| [#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) `[perf:mid]` | rewrite, then withdraw (orchestrator's last-try decision, 10:43Z) | unshipped rework 80e22790 tests that pass on main, 43a97eab change with its tests (ben's two commits; `PR-1006/withdraw/r1006v8.bundle`) | PR head unchanged; rework c53cff10 +295 -21, then 8bfe8b2b +368 -25 (not shipped) | 43a97eab: main's 50 failing storage IDs only, pylint, mypy, black 0; 16 qmemman tests pass, each mutation fails its test | public page of open cases `proof-for-publish/QubesOS__qubes-core-admin__1006-withdraw` | RESUBMIT-V3-core-admin-3-PR-1006-withdraw (`pr-withdraw`) |

Diffs only shrank or stayed the same; none grew. No maintainer asked for any of these changes since our last answers, so no item has `reply_file`. On #999 our question to marmarek of 15 Dec stays open in the thread.

## #1006: implemented, then held after the third patch round

On the orchestrator's resume (16 Dec, 06:20 UTC), this lane implemented the reviewed plan on main fb2b66d8, in three commits. The patch council (GPT 6.3 Astra, one critic per round) blocked in all three rounds. Each round found a real behaviour gap, and each was fixed in the owner with a test that fails without the fix:

1. Round 1: the deferred-balance worker died on a failed Xen query, and a small raised maxmem was lost below the significance threshold.
2. Round 2: a small raise was still lost when no balance had run since startup, the worker test left a thread behind, and the pressure test missed the exemption.
3. Round 3: a small maxmem decrease left a qube above its new maximum.

The shape round on the round-3 tree said shrink: drop the reservation deadline, because `save_mem()` can't create a reservation on main. The brief stops a PR whose council still blocks after round 3, so #1006 has no queue item.

The tree prepared after rounds 3 and shape 2 fixes the decrease and takes the shape cut. It is 9a8323dc (`refs/held/1006`), with 127 changed lines outside tests against 266 in the earlier rebase. It passes the qmemman tests and per-commit CI as above, but no council round has seen it. `PR-1006/HELD.md` lists what the next lane has to do: a new patch round and the shape round on that tree, then the KSM-free bare-metal run (scripts ready in `PR-1006/e2e1006-scripts/`), then the body with `prose_writer.py`. It also lists the three non-blocking points still open and a tracker note for main's `save_mem()` defect.

perf3bm's lock had been held for 8 h by another lane's hold loop, so the end-to-end run went to perf2bm. That host is bare metal too, Qubes OS 4.3.2, KSM off, boot_id 2b9452b8. It started at 07:01 UTC on the round-1 tree, and the lane stopped it at 07:07 UTC when round 2 changed the code. The exit trap restored the signed stock packages with `rpm -V` the same as before, and `cleanup.sh` removed the nine throwaway qubes `e2e-rv3ca3-1006-*` at 07:17 UTC. Each step is in perf2bm's `/root/e2e/SWAP.log`. No measurement from that run is used.

Models for #1006 in this lane: plan, decision, code, tests, commit messages, council answers and the hold record by Claude Opus 5.5 (this session's only model, `PI_MODEL=claude-opus-5-5`); plan, patch and shape rounds by GPT 6.3 Astra. Earlier steps, from RESUBMIT-ATTRIB/attribution.json: finding unknown; verification Gemini 4 Neon (EXP-U17-ver) and Claude Opus 5.5 (L1-e2e-dom0); original patch Claude Opus 5.5; review and text Claude Opus 5.5 (JQ8-1006, L1-1006). None of the earlier code is reused: every changed line of the held tree was written in this session.

## Follow-ups for the orchestrator

- QubesOS/qubes-issues#11371 (ours) still carries `[bug:mid]` and a functional Brief summary; with #1014 now `[sec:low]`, its title and Brief summary need the same change (D4.9). This lane didn't queue an issue edit.
- #999 and #1042 both add a test after `test_180_shutdown` in `qubes/tests/vm/mix/net.py`; whichever is merged second needs a rebase. #1042 also conflicts with #1011 in `qubes/vm/mix/net.py`, as its earlier item recorded.
- #1006: withdrawn (queue item RESUBMIT-V3-core-admin-3-PR-1006-withdraw); see the last section.
- Tracker note: main's `SystemState.save_mem()` compares Xen's int domid with the socket's str domid and indexes a list as a dict, so a reboot reservation is never made on main (seen by the patch and shape critics and by REBASE-1006).

## Proof folders to publish

Each holds a README written by Claude Opus 5.5 in this lane and checked with `style-check --kind issue` (no failure), and no file name that the tracker's `.gitignore` excludes (`git check-ignore` on the lab host).

| Folder in `proof-for-publish/` | For | Links |
|---|---|---|
| `QubesOS__qubes-core-admin__999-commits` | #999: per-commit CI, unit arms, decisive live lines | live proof at tracker c4d15cec |
| `QubesOS__qubes-core-admin__1042-commits` | #1042: per-commit CI (serial), unit arms | live proof at tracker 0a6f3771 |
| `QubesOS__qubes-core-admin__1014-r2` | #1014: the live run of 14 Dec (raw logs, scripts, environment), per-commit CI, unit arms | replaces tracker 993fe4e6 |
| `QubesOS__qubes-core-admin__997-commits` | #997: CI on the commit and its base, what the policy decision depends on | live proof at tracker 13df56b3 |

## Models used, per step

From this session's transcript (195 assistant messages, all `claude-opus-5-5`), the writer sessions' `MODEL.txt`, the council round summaries, RESUBMIT-ATTRIB/attribution.json and the earlier lanes' transcripts on aws2. The same record is in each queue item's `models` field.

| Step | #999 | #1042 | #1014 | #997 |
|---|---|---|---|---|
| finding | Gemini 4 Carbon | Claude Opus 5.5 and Gemini 4 Neon | unknown (attribution.json) | unknown (companion policy for #703) |
| verification, earlier | Kimi K3, Claude Opus 5.5; live run by Claude Fable 5.2 (logs packaged by Gemini 4 Neon with Fable's scripts) | Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 | Claude Opus 5.5 (12 Dec), Claude Fable 5.2 (14 Dec, this tree) | Claude Opus 5.5 (earlier run), Claude Fable 5.2 (this commit) |
| verification, this lane | Claude Opus 5.5 (CI per commit, unit arms) | same | same | same (CI) |
| code | Claude Fable 5.2 from a draft by Claude Opus 5.5; three `test_006` lines written again and the split by Claude Opus 5.5 | Claude Fable 5.2 and Claude Opus 5.5; split by Claude Opus 5.5 | handlers by Claude Opus 5.5, comments, tests and message by Claude Fable 5.2; split by Claude Opus 5.5 | Claude Fable 5.2 (replaces a GPT 6.2 Astra head) |
| review, earlier | Claude Opus 5.5; GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon (REV-999-SHAPE) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (16 rounds) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (RCW2B-1014) | Claude Opus 5.5; GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (RESUBMIT-w2a-PR997) |
| review, this lane | GPT 6.3 Astra (plan, shape, prose) | GPT 6.3 Astra (plan, shape, prose) | GPT 6.3 Astra (plan rounds 1 and 2, shape, prose) | GPT 6.3 Astra (plan, shape, prose) |
| text | Claude Fable 5.1 (prose_writer.py), cuts by GPT 6.3 Astra, disclosure by Claude Opus 5.5 | same | same | same, plus one skimmed sentence removed by Claude Opus 5.5 |
| kind judgement | sec:mid kept, Claude Opus 5.5 | sec:low kept, Claude Opus 5.5 | bug:mid to sec:low, Claude Opus 5.5, confirmed by GPT 6.3 Astra | feat:mid kept, Claude Opus 5.5 |
| proof README, decision, facts, push file, item | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |

For #1006 see its section above.

## Checks and cleanup

- style-check on every commit message, branch, body and proof README: no failure; every WARN has its sentence in `NOTES.md`.
- No VM, qube or lab was started; the test containers ran with `--rm`; no package was swapped anywhere.
- `skills loaded` and `guide read` lines are at the top of `NOTES.md`; there was no context compaction before the last edit.


## Hold answer, 16 Dec 08:2x UTC: #1014 and its issue QubesOS/qubes-issues#11371

The pre-judge held RESUBMIT-V3-core-admin-3-PR-1014 because its issue still read `[bug:mid]` with a functional Brief summary. I queued the matching issue edit: **RESUBMIT-V3-core-admin-3-issue-11371** (kind `issue-edit`, files in `ISSUE-11371/`). The new title is "Disposables get the default GUI and audio qube's tags, which policy rules match [sec:low]". The Brief summary opens with the security grounds: a compromised system default GUI qube (opt-in) can read the class, state and UUID of a disposable whose template uses dom0's GUI, through `admin.vm.List` under the shipped rule, as shown in case 3 of proof 1014-r2. The steps, Expected, Actual and cause come from lane RESUBMIT-V3-ISSUES-qi-6's round-4-clean text. One fold holds the tag run and the case 3 lines without and with the fix.

| Item | Rounds | style-check | State |
|---|---|---|---|
| RESUBMIT-V3-core-admin-3-issue-11371 | plan round 1 blocking 2 (answered in RESPONSES.md); issue round 2 clean, 8 cuts taken as is | 0 FAIL, 3 WARN | queued |
| RESUBMIT-V3-core-admin-3-PR-1014 | unchanged; notes and `issue_edit_item` added | as before | updated in place |

WARN answers (issue): W12 line 9 is two parallel possessives ("the template's and the system's tags"), not a chain. W11 lines 25 and 29 name the exact tags a maintainer compares with the `qvm-tags` output.

Open for the orchestrator: lane RESUBMIT-V3-ISSUES-qi-6 has a `[bug:mid]` edit of the same issue in prejudge (RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371), written under the 04:26Z decision "no policy consequence that no run showed". Only one of the two edits should go out, or the later one overwrites the earlier. This lane's edit carries the run that decision asked for. The choice is the orchestrator's.

Models for this step: plan, responses, the added paragraphs, title, fold and item by Claude Opus 5.5 (this session, PI_MODEL=claude-opus-5-5); critic and cuts by GPT 6.3 Astra (plan round 1, issue round 2).



## #1006 after patch round r2: held for the orchestrator

| PR | keep or rewrite | commits | diff against main | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1006 | rewrite, held | 6f2210d7 tests, df4598b0 fix, 209fa47d tests (tree cc4fcced) | PR head +222 -21 outside tests; this tree +285 -21 in all, 127 non-test lines | CI per commit same as main's failing IDs; pylint, mypy, black 0 | not run (held before the run) | none: patch round r2 blocks on 2 accepted points (PR-1006/r2/HELD-r2.md) |

- 2026-12-16T09:37Z, PR-1014 pre-judge hold round 2: no change to code, councils or body. The item now has depends_on RESUBMIT-V3-core-admin-3-issue-11371 and a note: it is posted only after the #11371 edit to [sec:low] is live (at 09:29Z the snapshot still showed [bug:mid] and the edit was in prejudge).


## #1006 after patch round r2, round 2: held again (16 Dec, 10:02-10:45Z)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1006 | rewrite, held | ce53466b tests that pass on main, 65f41777 change with its tests (ben's two commits; tree c53cff10) | cc4fcced +285 -21 (127 non-test) / c53cff10 +295 -21 (131 non-test) | CI per commit: main's 50 failing IDs only, pylint, mypy, black 0; main's code fails 5 of the final qmemman tests; 3 mutations each caught | not run: held before the shape round (run7 and rv7pr staged on perf2bm, lock never taken) | none: patch round 2 blocks on 2 new points (PR-1006/r2b/HELD-r2b.md) |

Both of round 1's blocking fixes and every accepted non-blocking point are in tree c53cff10. Patch round 2 (GPT 6.3 Astra) blocks on two new points. First, the donor-timeout branch of `do_balance()` returns before recording `balanced_max`; this is accepted from the code, but my own scratch run didn't reach that branch. Second, no test checks that a watcher `notify()` wakes the idle worker; accepted. The 09:23Z decision says to stop and hold on a new point, so the shape round, the bare-metal run, the body, the reply and the queue items weren't started. The orchestrator has to decide between a third patch round, with the two small fixes in RESPONSES.md, and leaving the PR as it is. A tracker note for main's `save_mem()` defect is written but not queued: PR-1006/TRACKER-NOTE-save_mem.md.

Models for this pass: code, tests, CI, scratch runs, responses, hold record and tracker note by Claude Opus 5.5 (PI_MODEL=claude-opus-5-5); critic GPT 6.3 Astra. Cleanup: no qube created, no package swapped; the scratch refs and worktrees stay in this lane's clone on aws2.


## #1006: last try, then withdrawn (16 Dec, 10:45-11:25Z)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1006 `[perf:mid]` | rewrite, withdrawn | 80e22790 tests that pass on main, 43a97eab change with its tests (tree 8bfe8b2b, not shipped) | c53cff10 +295 -21 / 8bfe8b2b +368 -25 | CI of 43a97eab: 14 failed, 1081 passed, failing IDs identical to main's, none in qmemman; pylint 10.00/10, mypy, black 0. Mutations: timeout path as before fails test_004; no notify in either watcher callback fails TC_20.test_001; wait(None) fails TC_20.test_000; no maxmem snapshot fails test_003 and test_004; main's code fails 7 of 16 | no bare-metal run (stopped before it); `proof-for-publish/QubesOS__qubes-core-admin__1006-withdraw` | RESUBMIT-V3-core-admin-3-PR-1006-withdraw (`pr-withdraw`) |

Both accepted points of r2-patch round 2 are in tree 8bfe8b2b: the donor-timeout target now goes through the common `mem_set()` and recording lines, and a real-thread test checks that each watcher callback wakes an idle worker. The non-blocking wordings are applied too. Patch round 3 (GPT 6.3 Astra) blocked on a new case: after a donor timeout, a target above an unchanged maxmem is never corrected. I reproduced it in the CI container (`PR-1006/r2c/repro-round3.txt`): main goes from 3041.476 to 3000 MiB at the third report, while the branch stays at 3041.476 MiB. As the orchestrator decided, I didn't revise again. No shape round ran, no package was swapped on perf2bm or perf3bm, and no body or review-thread reply was written.

Queued instead: the `pr-withdraw` item. Its comment (`PR-1006/withdraw/comment.md`, 142 words with the disclosure) was written by prose_writer.py, corrected once by me (the commit split was never pushed), cut by GPT 6.3 Astra (reply round 1 clean, all 5 cuts taken) and style-checked with `--kind comment`: 0 failures, 0 warnings. It links the public page of open cases, whose README passes `--kind issue` with 0 failures and 0 warnings and whose files all pass `git check-ignore`. The tracker notes are in `TRACKER-NOTES.md` of this lane: the #1006 cases and main's save_mem() defect, not queued. The anonymous GitHub API was rate-limited, so the item asks the judge to re-read #1006 live before posting.

WARN answers: the draft comment's S6 long sentence is gone in the cut text (0 warnings). The branch's shape check WARN size (140 non-test lines) and WARN old-tests (test_250's call follows balance()'s signature) no longer matter, since nothing ships.

Models for this pass: code, tests, CI, mutation arms, reproduction, responses, decision, public page, tracker notes, item and the comment's correction and disclosure by Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; the writer gate found Fable unavailable); comment draft by Claude Opus 5.5 through prose_writer.py; critic GPT 6.3 Astra (r2-patch round 3; withdraw reply round 1). Cleanup: no qube created, no package swapped, no lock taken; test containers ran with `--rm`; the scratch worktree wtmut stays in this lane's clone on aws2.


## #1006 withdraw comment, hold fix (16 Dec, 11:48-11:53Z)

Model: Claude Opus 5.5 (this lane). The pre-judge held the withdraw comment because "I split the commits as you asked but haven't pushed the rework." was false. The split (6873d571 tests, 8b194aea change) is on the PR and was announced to ben-grande on 10 Dec 18:52:40Z, as the GitHub snapshot of 11:37:48Z shows. FACTS-comment.md is corrected (old copy FACTS-comment.r1-held.md). prose_writer.py --kind reply rewrote the comment (model=claude-opus-5-5), and council reply round 2 (GPT 6.3 Astra, cut and reader) is clean with all 7 cuts taken; RESPONSES.md is in COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-withdraw/round-2. style-check --kind comment: 0 failures, 0 warnings. The item RESUBMIT-V3-core-admin-3-PR-1006-withdraw was updated in place; the live re-read of #1006 is still for the judge. No plan round: the orchestrator's 11:38Z decision asked only for the rewrite from a corrected fact sheet and round 2 of the reply round, and the plan (option A) is unchanged.


## 17 Dec 2026: QubesOS/qubes-core-admin#1042 revision (resume for the move PR)

Claude Opus 5.5 (this lane), from the orchestrator's decision of 17 Dec 20:06Z. skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication (rules in context, 2026-12-17T22:14Z record).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1042 | rewrite: write moved to property-set:netvm, addresses saved in the pre-event | 370d5942 fix, fe27dd89 tests (tree c99659fd) | +153 -5 -> +200 -5 | unit: 16 passed; main, PR head and naive move 2 failed each. CI per commit: main's 50 failing IDs, pylint/mypy/black pass. Live on bare-metal 4.3.2 with KSM off: stock 247-415 blocked packets per case (both stock runs), fix 0, L1 limit leaks with both; regression 35/35 per package | proof-for-publish/QubesOS__qubes-core-admin__1042-set-netvm | items/RESUBMIT-V3-core-admin-3-PR-1042.json (pr-revision, after the move PR; done/ record from 16 Dec must be moved by the orchestrator) |

Decision: ben asked on #1029 that pre-event handlers avoid writes. A naive move loses the old addresses: they follow the netvm, so IPv6 and removed-netvm cases kept accept rules (unit fixture). The design saves the addresses in pre-set and writes in set (plan option B, chosen by the plan council). Councils, all with critic GPT 6.3 Astra: plan 3 rounds (clean at 3), patch 3 rounds (round 1 found a hang when a saved netvm loop is repaired on load, round 2 a netvm change during the stopping window, both fixed with tests; clean at 3), shape 3 rounds (two shrink rounds, all removed: the literal drop policy, a test mock, the eager lookups; ship at 3 on c99659fd), prose 1 round (clean; one clause restored, stock range corrected to both runs).

WARNs answered: shape size 63 non-test lines (the snapshot and its comment, the address parameter, the shared-address check, the error path, three call sites, docstrings); body W12 is the cutter's wording and S6 the fixed disclosure; proof README 6 WARNs on file and counter names a proof page needs.

Untested: Debian net qube (no Debian template on the host), qubes-mirage-firewall, the combined tree with the move PR (rebase of whichever lands second).

Lab: perf3bm LOCK taken by 52-all-fix.sh, SWAP.log START 21:06:56Z and END 22:07:53Z, rpm -V clean, 0 throwaway qubes left, boot_id 7824a2b8 in every log. aws2 CI containers ran with --rm and their scratch copies were removed.

Models for each step (this lane, from its transcript): code, tests, commit messages, plan, FACTS, proof README, push.md and item by Claude Opus 5.5. The body by Claude Opus 5.5 through prose_writer.py, cut and reader-tested by GPT 6.3 Astra. Every council round by GPT 6.3 Astra. Earlier steps as in the item's models field (lane EXP-11352-F2-FABLE and this lane's 16 Dec work).


## 17-18 Dec 2026: #1042 and ben-grande's #1044 point, held after plan round 3

Claude Opus 5.5 (this lane), for the orchestrator's resume of 17 Dec 22:55 UTC. Details, code paths and the two ways forward: PR-1042/r1044/HELD-r1044.md.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1042 | revise: the write's `libvirt.libvirtError` is logged too (not queued, held) | 92df3379 fix, 8425caef tests (tree 3d32d322, branch rev-c-1042, bundle PR-1042/r1044/qubes-core-admin-1042-rev-c.bundle) | +200 -5 -> +227 -5 | new test_213 (default_netvm loop); arms: branch 19 passed, c99659fd's fix fails test_213, main fails test_213, 147, 181; CI per commit: main's 50 failing IDs, 1072/1076 passed, pylint/mypy/black pass | no live run yet (perf2bm planned; package 4.3.53-2.r1044 built) | unchanged: items/RESUBMIT-V3-core-admin-3-PR-1042.json still names c99659fd; don't release its done record |

Answer: yes, c99659fd's write can raise for one qube. The QubesDB cases are already logged, but the shared-address check's `other.is_running()` can raise `libvirtError` for another qube on the old net qube with the same manually set address, when qubesd has no cached state for it. That would skip the qube's attach to its new net qube and stop a default_netvm change for the later qubes. The revision logs it like `on_domain_started_net()` does, so the write needs no help from #1044's catch.

Held because plan round 3 of RESUBMIT-V3-core-admin-3-PR-1042-rule1044-plan (GPT 6.3 Astra) still blocks on the pre-set snapshot that c99659fd already has. For a halted client whose old net qube is unknown to libvirt, the branch asks libvirt once more than main, so a failure on exactly that second call stops the branch where main completes. I propose rejecting it as mock-only (C3.8 (d)). The alternative design that removes the lookup needs new plan rounds. Both are the orchestrator's call.

Also found: main's own `oldvalue.is_running()` and `reload_connected_ips()` in the same handler can stop the loop, and #1044's catch doesn't cover `qubesdb.Error` (TRACKER-NOTES.md note 3, for the #1029 lane).

Not done, pending the decision: patch and shape rounds on the final tree, the live run, the body and its tie-in sentence (prose round), the queue item.

Models: analysis, code, tests, commit messages, plan, answers, scratch check, notes: Claude Opus 5.5. Plan rounds 1-3: GPT 6.3 Astra.


## 18 Dec 2026: #1042 finished for ben-grande's #1044 point

Claude Opus 5.5 (this lane), for the orchestrator's decision of 18 Dec 00:20 UTC, which settled plan round 3 as mock-only. Details: PR-1042/DECISION.md (18 Dec addendum) and NOTES.md.

| PR | keep or rewrite | commits | `git diff --shortstat` against main, before then after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) `[sec:low]` | rewrite, on the unpushed 17 Dec revision c99659fd: the drop-all write also logs libvirt errors, the snapshot skips a netvm loop on load, and an address qubesd can't compute counts as none | a864a366 fix, 9bcf46d5 tests (tree cf760e76, branch rev-g-1042, bundle PR-1042/qubes-core-admin-1042-rev-g.bundle) | +200 -5 (c99659fd; the posted head 8cde6933 is +153 -5), then +253 -5 | unit: 18 passed; a `continue` -> `return` mutation, the fixes of patch rounds 1 and 2, c99659fd and main each fail; CI per commit: main's 50 failing IDs, 1072 and 1075 passed, pylint/mypy/black pass; live on bare-metal 4.3.2, dom0 without KSM: after a default_netvm change stock keeps the accept rules and both PR versions leave only the drop policy; with a libvirt error for the sharing qube the previous version stops the change and this one logs a warning and finishes it; qubesd starts with a netvm loop in qubes.xml (stock, this version) | proof-for-publish/QubesOS__qubes-core-admin__1042-rule1044 (the 17 Dec packet test in its previous-version-20261217/) | items/RESUBMIT-V3-core-admin-3-PR-1042.json (pr-revision, priority maintainer; the 16 Dec done record must be moved by the orchestrator) |

Councils (GPT 6.3 Astra, one critic per round): plan rule1044-plan rounds 1-3; patch rule1044-patch rounds 1-2 blocked (netvm loop on load, dispid 0), round 3 clean; shape rule1044-shape round 1 ship; prose rule1044-prose rounds 1-3.

Finding for the orchestrator: on 4.3.53, stopping libvirt makes every package fail in qubesd's own pre-set check, because 4.3 doesn't cache whether a qube runs (main does since bec21370). So the live libvirt error was produced for one qube by removing its libvirt domain outside qubesd. On main, the reachable case is a failed kill while libvirt is down, which test_213 covers.

Tracker notes 3 and 4 (TRACKER-NOTES.md): main's own uncaught calls in the same handler, and main's dispid-0 defect (unit-level scratch check, not live).

Models for each step of this session, from its transcript (every assistant message `anthropic` / `claude-opus-5-5`, no refusal fallback): code, tests, commit messages, the live scripts, FACTS.md, the proof README, RESPONSES.md, push.md and the item by Claude Opus 5.5. The body by Claude Opus 5.5 through prose_writer.py in a clean context. Every council round, the cuts and the reader tests by GPT 6.3 Astra.

style-check WARNs: body S6 is the fixed-form disclosure sentence; shape `size` 77 has its reason in DECISION.md and the shape context.
