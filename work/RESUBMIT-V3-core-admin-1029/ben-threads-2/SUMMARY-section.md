
## ben-grande's 17 Dec answers on #1029: the regression tests in #1029 and the handler move as a draft PR (17 Dec 14:21-18:40 UTC, Claude Opus 5.5)

ben-grande answered both review threads of QubesOS/qubes-core-admin#1029 on 17 Dec: regression tests for changing the net qube of a running HVM and a Windows HVM are "worth it" even after QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 (r4959710479), and `detach_network()` should move to `property-set:netvm`, "Even if it is a PR separate from this one" (r4959664519). GitHub was checked before writing (snapshot of 15:49 UTC plus two anonymous API calls at 16:40 UTC): nothing newer than his two comments on #1029, nothing new on #231 or #78.

Decision (PLAN.md in ben-threads-2/, plan council rounds 1-3, clean at round 3): #1029 becomes the regression tests (one tests commit; the refusal is dropped, because it would block the switch #231 and #78 make work), and the handler move is a separate PR, opened as a draft because a failed detach now comes after the value is stored, which needs ben's decision. No Windows integration test: the suite skips Windows templates when it finds templates by itself, and a Windows qube with Qubes Windows Tools loses its address after a switch until `network-setup.exe` runs again, on stock and with both fixes; the net.py reply asks ben what the Windows test should check.

### Items queued (all `"lane": "RESUBMIT-V3-core-admin-1029"`, `"priority": "maintainer"`)

| Item | Kind | Target | Tree | Council |
|---|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-ben2-pr1029 | pr-revision, title `tests: change netvm of a running HVM [sec:mid]` | QubesOS/qubes-core-admin#1029 (replaces head 5d9c809f) | `a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc` (head d03c14f3) | plan 1-3; patch `-tests-patch` rounds 1-2; shape `-tests-shape` round 1; prose `-ben2-pr1029-body` rounds 1-2 (clean; round 1's cut dropped the security-grounds verb, restored and re-cut in round 2) |
| RESUBMIT-V3-core-admin-1029-ben2-move-pr | new-pr, draft, `Detach the old net qube in property-set:netvm [bug:low]` | QubesOS/qubes-core-admin | `ef1bd7e445e11fb7d2ebd56583aad96bc4acf467` (head 8bea6f57) | plan 1-3; patch `-move-patch` rounds 1-3 (clean at 3); shape `-move-shape` round 1 (ship); prose `-ben2-move-body` round 1 (clean) |
| RESUBMIT-V3-core-admin-1029-ben2-reply-622 | reply in the net.py:622 thread (in_reply_to 4947011327), after the pr-revision | QubesOS/qubes-core-admin#1029 | n/a | reply `-thread-622-tests` round 1 (clean) |
| RESUBMIT-V3-core-admin-1029-ben2-reply-2052 | reply in the app.py:2052 thread (in_reply_to 4947035467), after the new PR, `fill_links` MOVE_PR_URL | QubesOS/qubes-core-admin#1029 | n/a | reply `-thread-2052-move` round 1 (clean) |

Proof folder: `proof-for-publish/QubesOS__qubes-core-admin__netvm-change-tests/` (README.md written by Claude Opus 5.5; one page for both PRs and both replies; the host name is scrubbed; no file name matches the tracker's ignore patterns). PR bodies carry PROOF_URL; the 2052 reply carries MOVE_PR_URL.

### Evidence (bare-metal Qubes OS 4.3.2, KSM off, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd; LOCK and SWAP.log START/END for every part, stock packages restored with `rpm -V` the same as before, throwaway and test qubes removed)

| Run | Result | Logs (proof folder) |
|---|---|---|
| #1029 tests, stock packages (xen 4.19.6-7, stubdomain 4.3.4-1) | test_115 passes; test_116 fails at the last ping after the switch (`AssertionError: 4 != 0`), IPv4 and IPv6 class | `logs/integration/integ-stock3-v{4,6}.log` |
| #1029 tests, builds of #231 and #78 (`.fix`) | both pass, IPv4 and IPv6 class | `logs/integration/integ-fix3-v{4,6}.log` |
| #1029 tests, stock again | test_116 fails the same way, test_115 passes, both classes | `logs/integration/integ-reverted3-v{4,6}.log` |
| handler change, installed `qubes-core-dom0` 4.3.53 `.r1029` | `default_netvm` set to its current value: stock and stock again disconnect the running qube (no vif, ping exit 2), the change keeps it (vif kept, ping exit 0); other switches as on stock | `logs/run-a.log` |
| handler change, existing network tests 000, 001_* (6), 110-114 | 12 tests pass | `logs/integration/integ-move-{a,b,c}.log` |
| Windows qube with Qubes Windows Tools, stock and `.fix` | vif and route move to the new net qube; Windows keeps only 169.254.25.67 and gets no reply for 60 s; a reply 2 s after `network-setup.exe` reruns; same on both | `logs/run-a.log` |
| unit tests (CI container) | new test_210/test_211 fail on main and with the fix reverted, pass with it; early-write mutant fails test_211 alone; full suite same failures as main; black, pylint 10.00, mypy as main | `logs/unit-arms.txt`, `checks/` |

### Corrections made during the runs (all before any text was written)

- The first version of `test_116` configured the emulated card in the guest; the stock run showed `Error: ipv4: Address already assigned.`: the qube's own network setup configures the card at boot (`get_qubes_managed_iface` picks the interface with the qube's MAC). The setup block was removed.
- The second version took `test0` down in the old net qube; on stock packages `test_116` then passed, because Linux keeps the local route of an address on a downed interface and the old net qube still answers (checked in network namespaces: exit 0 with the link down, exit 1 with the address deleted). The shared helper now deletes the address. Only the third version's runs (part E) are in the PR body; the earlier windows' logs are kept under `logs/superseded/` and `logs/` on the proof page.
- Two lab-only adaptations, not in either PR: `qubes-guid` started for the test qubes (no GUI daemon runs in the host's session, so `qubes.WaitForSession` never returned), and a guard in `remove_vms()` for a dom0 without a default net qube (`qubes/tests/__init__.py:1177`).
- Lab: my stop of part D at 17:46 UTC raced its package swap, so the END line I wrote then was wrong; a correction NOTE followed at 17:47:36 and part D unwound itself (its own END at 17:48:58, stock packages, `rpm -V` same). Our first stock window (part B) ran with qubesd stopped from 16:44 to 17:04 UTC while REV-1438 was running trials; a NOTE for that lane is in SWAP.log (16:51:10) and part B stopped after that window.

### Model record (per step, from the transcript: every assistant message of session 01a28461 is claude-opus-5-5)

| Step | Model |
|---|---|
| decision, plan, fact sheets, proof README, queue items, this summary | Claude Opus 5.5 |
| plan critique (rounds 1-3) | GPT 6.3 Astra |
| #1029 tests commit, from its first version (code and message), and its three versions | Claude Opus 5.5 |
| handler change and its unit tests, both commit messages | Claude Opus 5.5 |
| patch reviews: tests rounds 1-2, handler change rounds 1-3 | GPT 6.3 Astra |
| shape reviews: tests (tree a5de6b3f, ship), handler change (tree ef1bd7e4, ship) | GPT 6.3 Astra |
| run scripts (parts A-E), lab adaptations (guid-watch.sh, the remove_vms() guard), reading the runs | Claude Opus 5.5 |
| #1029 body, draft PR body, net.py reply | Claude Opus 5.5 (prose_writer.py, writer gate) |
| app.py reply | Claude Fable 5.1 (prose_writer.py, writer gate) |
| cut-only rounds with reader test: #1029 body rounds 1-2, draft PR body round 1, both replies round 1 | GPT 6.3 Astra |
| the fixes the tests check (QubesOS/qubes-vmm-xen#231, QubesOS/qubes-vmm-xen-stubdom-linux#78, 16 Dec) | Claude Fable 5.1, reviewed by GPT 6.3 Astra |

No refusal fallback answered any step: every assistant message of this session (01a28461) is claude-opus-5-5, and the council logs name gpt-6.3-astra as the critic of every round.

### Style-check warnings answered

- #1029 body: 0 failures, 1 warning (S6 on the fixed-form disclosure sentence, kept as one sentence). Draft PR body: the same. Both replies: 0 failures, 0 warnings. All three commit messages: 0 failures, 0 warnings. Shape: #1029 branch 0/0; draft branch 0 failures, 1 warning (size, 49 changed non-test lines: moving the detach also moves the deferred-netvm write, lets a deferred change to no net qube fire `property-set:netvm` and drops the netvm guard in `detach_network()`; stated on the proof page and in the shape round's context).
- Proof README (`--kind issue`): 0 failures, 21 warnings, kept as a technical record: S6 long sentences (6) and S11 parentheticals (4) in paragraphs that name versions, log files and commands together; W11 identifier density (7) where a reader must find the test names, functions and paths; W12 possessives (3) on "the host's session", "the framework's cleanup" and "the qube's own network setup", which read plainly.

### Tracker notes (not submitted)

`ben-threads-2/TRACKER-NOTES.md`: default_netvm propagation to templates, the Windows Tools address loss after a switch, the framework's cleanup crash without a default net qube, the inactive stubdomain vif entry that #231 moves for a Windows qube on the Tools driver (worth a look on our own #231), and the lab lock leak by a restarted policy agent.

### For the orchestrator

- The two older #1029 items still in `held/` (RESUBMIT-CODE-core-admin-1029, TIGHTEN-POSTS-20261214-r03-QubesOS-qubes-core-admin-1029) are superseded by RESUBMIT-V3-core-admin-1029-ben2-pr1029 and should stay held or be dropped.
- The draft PR opens as a draft on purpose (open design question on failed detaches), not for missing evidence; qubes-maintainer-review 0b.10 prefers ready PRs, so a judge may want to confirm that choice.
- Order: the pr-revision before the net.py reply (`after`), the draft PR before the app.py reply (`after` plus `fill_links` MOVE_PR_URL); both PR bodies carry PROOF_URL for the one proof folder.
- A side observation for our own QubesOS/qubes-vmm-xen#231 (tracker note 4): for a Windows qube on the Tools driver, #231 re-adds the stubdomain's inactive vif entry on the new net qube; not checked further here.
