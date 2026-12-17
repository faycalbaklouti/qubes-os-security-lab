# OPENQA-UPDATE-20261217: openQA "Qubes OS updates" R4.3 build 2026121704-4.3, dispvm regression from our #1005

Priority: maintainer. This pass answers ben-grande's status-room message of 17 Dec 20:45:53 UTC (event
$qiYSW947nmGtbULpR639GB6ozuGr80HTRy121KF_iAA): "Reply with details what didn't work related to cleanup on early
startup. Also try to fix it, instead of reverting it."

## Result

1. **Reply for ben, ready to post** as a thread reply under his message: `texts/matrix-reply-ben-3.final.md`
   (sha256 85b8df9a43e89948bae6b4bcb114d39601a2b762fbe068b96c067ced6f870b88, marker `texts/READY-ben-3`). Council
   OPENQA-UPDATE-20261217-matrix-reply-3 round 1 (cut + reader, GPT 6.3 Astra), clean; RESPONSES.md answers every
   point. Six one-topic paragraphs: what `cleanup()` did in test_016 with the log lines, why every later teardown
   failed, which three #867 commits #1005 left out, why those commits hung `qvm-start` on 4.3, the second hang and
   two side effects (main by code reading only), and the fix.
2. **New finding behind ben's "it is not clear why it didn't work":** release4.3 lacks ben's "Clean return logic on
   transport success or failure" (0124bd1b, main only, via PR #751). Without its `finally:`, the Admin API neither
   answers nor closes a call whose handler is cancelled, and `cancel_start()` cancels exactly that handler for
   `qvm-start`. In-process check with the real protocol, handler and `cancel_start()` (stub qube): main and
   release4.3 + cherry-picks + that change give the client EOF; release4.3 + cherry-picks alone give nothing in 3 s
   (proof `unit/cancel-check.log`). Our earlier notes said main has the same `respond()`; that was wrong.
3. **Fix: the held cleanup-lock patch, unchanged** (tree 23f57aaf on release4.3 d092db8b, still the branch head at
   21:45 UTC). Maintainer-view review of release4.3 against main in `fix/PLAN.md` (last section): finishing the
   backport (cherry-picks plus 0124bd1b) is closest to main, but the experimental backports showed an outside-destroy
   hang, leftover LVs after a cancelled start and a net qube left paused, none of them on signed 4.3.55; fixing those
   changes ben's cancellation design, which belongs on main first. Council OPENQA-UPDATE-20261217-dispvm-v2: round 1
   plan (4 blocking points, answered: version, wording of the LV observation, what ran, whole-job run rejected with
   reason), round 2 clean, choice C. The shape review of this exact tree is COUNCIL/OPENQA-UPDATE-20261217-dispvm
   round 3 (GPT 6.3 Astra, "ship", TREE.txt 23f57aaf); no code changed since, so no new shape round.
4. **PR text rewritten** (title "Wait for a start in progress in DispVM.cleanup() [bug:mid]", the fix commit's
   subject): says it fixes the regression #1005 brought to release4.3 in 4.3.55, links ben's request, and asks for an
   openQA run of the whole dispvm job. Council OPENQA-UPDATE-20261217-dispvm-prtext-2 round 1 (cut + reader, GPT 6.3 Astra), clean; the cut texts taken with one restoration of fact (who changed the test harness), answered in RESPONSES.md. `planned/pr-body.md` sha256 896f8368f0f62a0deab3d26607c25602c981ea315627af2cdedb9e7b416be145, `planned/pr-title.txt` sha256 9592adb92e064306f0319fb84da833524b223d48c45cbdda6c5363fd2b1e3386; one PROOF_URL placeholder for the judge.
5. **Proof page updated** (`proof-for-publish/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/`, 71 files,
   README by Claude Opus 5.5): version, the respond() cause, the in-process check, the CPU-limited test_016 runs and
   three corrected table rows. No file matches the tracker's .gitignore (only the `!proofs/**/*.log` exception).
6. **Queue item updated in place** (`JUDGE-QUEUE/items/OPENQA-UPDATE-20261217-dispvm-pr.json`); the hold file stays
   for the orchestrator to remove. After posting, the reply promised "I'll link the PR here".

## Incident on perf2bm (needs the orchestrator)

Session 6 (21:16-21:30 UTC) ran integration tests with qubesd stopped. During TC_04+TC_10 on 4.3.55, lane
ENTRY-XEN-20261217-ver created and started `e2e-xenver-watch` and `e2e-xenver-victim`; our test process served those
Admin API calls, so the restarted qubesd never listed them, and our cleanup step destroyed both domains as untracked
(21:25:34Z). That lane's run is invalid and needs a rerun. Left in place, not touched: 8 LVs
`vm-e2e-xenver-{watch,victim}-{private,private-snap,root-snap,volatile}`, `/var/lib/qubes/appvms/e2e-xenver-*`, two
libvirt definitions; `qvm-create` will fail until they are removed. Logged in perf2bm `/root/e2e/SWAP.log` (INCIDENT
line). perf2bm is back on signed 4.3.53 with `rpm -V` as before, harness restored, no test qubes left, lock free.
This lane runs no more qubesd-stopped tests on shared hosts. That run's TC_04 failure is no evidence and isn't used.

## Testing state of the fix (what the PR says)

- User level, bare metal 4.3.2, signed 4.3.55 vs the patch (tree 23f57aaf): preload dropped while its halted net qube
  starts, twice each: 4.3.55 leaves it running untracked with three LVs, the patch kills and removes it after the
  start. Kill/shutdown during a start, failed starts, net qube client, plain/named/preloaded disposables as on 4.3.55.
- Integration: TC_21 and TC_20 fedora-44-xfce on both packages (same results), TC_10+TC_04 with the patch (6/6);
  openQA job 209536 shows TC_04/TC_10 passing on 4.3.55.
- test_016 itself doesn't hit the race on bare metal; four CPU-limited runs on 4.3.55 never landed in openQA's window
  (at 50 % the deleted preload's start failed in libxl instead). No paired run with the patch under the limit.
- Not run: the whole `system_tests_dispvm` job (no exclusive machine: aws3 and e2e1 time out from aws2, aws4's address
  answers with a different host key, which I didn't accept; #1005 got no openQA summary), TC_20 on Debian and Whonix,
  main. The PR asks the maintainers for an openQA run.

## Corrections to our own earlier records

- Version: #1005 is in qubes-core-dom0 4.3.55, not 4.3.54 (merge 8c29e525 after "version 4.3.54" 271eeb6a).
  Fixed in FINDINGS.md, PLAN.md, the proof page and the queue item. The earlier reply and follow-up didn't name it.
- "main has the same `respond()`" (PLAN.md, earlier SUMMARY): wrong, see result 2.
- Proof page: on 4.3.55 the outside-destroy case and the late kill fail within a second with the qrexec agent error,
  not after the 60 s timeout; after the outside-destroy hang the disposable was still listed after the qubesd restart.

## Style-check warnings and how they were answered

- Reply (`--kind comment`): 0 failures, 1 warning, W11 on the sentence with `preload-dispvm-max`, `''` and
  `disp3745`: ben needs all three verbatim to match the log lines under it.
- PR body (`--kind pr-body` with the title): 0 failures, 1 warning, S6 on the disclosure sentence, which keeps its
  one-sentence form.
- Proof README (`--kind issue`): 0 failures, 4 warnings: `models-line` (the per-step list belongs on the proof page),
  and three W11 sentences that name the package build, the test file contents and the harness line verbatim.
- Branch (`--kind shape`): 0 failures, 2 warnings on code from before the patch (`prod-copy` cleanup()/start(),
  `same-stmt` membership check), answered in the dispvm council rounds 2 and 3. Commit messages: clean.
- FINDINGS.md (`--kind issue`): 0 failures after splitting the two long sentences of the corrected fix section.

## Models (from this pass's transcript: every assistant message is anthropic/claude-opus-5-5, no fallback)

| Step | Model |
|---|---|
| Log reconstruction, code reading of release4.3 and main, in-process check, calibration runs, cleanup after the incident | Claude Opus 5.5 |
| Reply, PLAN.md decision section, FINDINGS corrections, PR text, proof README, this summary | Claude Opus 5.5 |
| Code and tests (unchanged tree 23f57aaf, written in the first pass) | Claude Opus 5.5 |
| Council: reply (matrix-reply-3 r1), decision (dispvm-v2 r1-r2), PR text (dispvm-prtext-2) | GPT 6.3 Astra (actual gpt-6.3-astra) |
| Shape review of tree 23f57aaf (dispvm r3, first pass) | GPT 6.3 Astra |

STATUS: see STATUS