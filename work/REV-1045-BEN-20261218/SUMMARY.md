# REV-1045-BEN-20261218: ben-grande's review of QubesOS/qubes-core-admin#1045

Priority: maintainer. Answers ben's comment of 2026-12-18 10:28:21 UTC
(https://github.com/QubesOS/qubes-core-admin/pull/1045#issuecomment-7837680261): cleanup() waiting for the whole start
is the downside of #1045, and he prefers backporting the set of commits that makes cleanup, kill and start work together.

## Result

1. **Reply queued**: `JUDGE-QUEUE/items/REV-1045-BEN-20261218-reply.json` (kind comment on #1045, `"priority":
   "maintainer"`, `not_before` empty). Text `planned/reply-ben-1045.md`, sha256
   8f9942d421333745192b4fbd0ae723fc1c413885b7cfdf32e1dc0a9927500b41, equal to council round 3's cut text. It concedes the
   trade-off with the measured cost of both options (#1045 waits 5.5 to 9 s, or 14 to 18 s when the preload first starts
   its net qube; the set removes the same preloads in under a second), reports the one hang of the set on release4.3 and
   its cause, and asks ben and Marek which they want for R4.3, arguing for neither. One PROOF_URL: the judge publishes
   `proof-for-publish/QubesOS__qubes-core-admin__release4.3-startup-cancellation-backport/` first. A first version of the
   item (10:44 UTC) was never posted; I held it with `not_before` while the live results came in and replaced it in place.
2. **readthedocs check: not caused by #1045** (`CI-FINDING.md`). The build of #1045's head (RTD 36741225) fails on five
   Sphinx warnings treated as errors: `doc/index.rst` lists `qubes-api`, which exists only on main (release4.3 has the
   index line from 684a72c4 but not `doc/qubes-api.rst` from #751), and four docutils errors in the
   `get_power_state()` docstring, which #1008's cherry-pick cut on release4.3 (our open #1018 restores it). #1005's head
   (RTD 36595528) failed with the same five warnings, #1018's (36592482) with only the `qubes-api` one. #1045 touches
   neither file. The release4.3 base commit has no RTD status; every recent main-based PR build passed. Nothing prepared:
   non-security, and #1018 is already open for the docstring.
3. **Backport of the set: prepared, tested, held** (not ready to send). Details below.

## The backport

| | |
|---|---|
| Bundle | `aws:/srv/qubes-lab/runs/completion-20261212/REV-1045-BEN-20261218/backport/qubes-core-admin-release4.3-startup-cancellation-backport.bundle` (sha256 0004a459f9ba121e0778aaf4116fe1f6626d4c5bcad09c12dfd6875210fae2c7), branch `r43-cancel-start-backport`, prerequisite `d092db8b` (release4.3, 4.3.55), fetched into a fresh release4.3 clone and checked |
| Head, tree | `ecdd53a7a86652e4b6fc5c9f0609eab6ecd00186`, tree `d10aaec10af5596d5fa61b68bae5a9931191452a` |
| Commits | 27fd033b "Clean return logic on transport success or failure" (0124bd1b, #751); cc245ae3 "Cancel startup on request for domain to stop" (9bb1f6d8); b53aae97 "Shield start cleanup from cancellation" (0be71ade); 6228f6f7 "Add tests for async_shield" (eac5a540); 3a938a7a "Skip halted exception on kill if cancelled start" (4baafb2b); a5dfe9a8 "Adjust the startup cancellation backport for pylint" (ours); ecdd53a7 "tests: check that a cancelled call closes the connection" (ours). ben is author of the five cherry-picks (`-x`), ours are by faycalbaklouti; unsigned |
| #1005 | kept as merged, including our follow-up 5e6c1d25: nothing in the set needs it gone, and reverting it drops `cleanup(force=)` and reopens the storage race it closed. A build without its wait still hangs (below), so it isn't the cause |
| Left out | the logging commits of #867 (67306cc8, ec707d46, 9e826513, a06632d3): no behaviour change, and ben said Marek may not want more to review |
| Conflicts | context only: release4.3 has no `notify_failed_startup()`, so the shield wraps its inline `domain-start-failed` calls (one bracketed line in 0be71ade and eac5a540); `respond()` predates 0843cf91, so 0124bd1b keeps release4.3's except blocks. The cherry-picks change the same +/- lines as upstream |
| Size | 81 production lines added, 24 removed (ben's set); our test 13 lines |

Why it is held: **gate 1 fails**. When a disposable's domain is destroyed with `xl destroy` while `qvm-run --dispvm`
starts it, the branch cancels the start and `qvm-run` gets no answer (150 s limit); the disposable stays listed even
after a qubesd restart. Signed 4.3.55 and #1045 fail at once and remove it. The domain-stopped handler holds its lock
while it waits for the cancelled start, and the start's cleanup waits for that handler (or, without our wait, for that
lock in `remove_from_disk()`). Test builds, not for submission (`patches/test-build-*.diff` on the proof page):

| Build | Outside destroy (S2) |
|---|---|
| signed 4.3.55 (B), #1045 (C2) | fails at once, removed |
| the branch (K) | hang; listed after a qubesd restart |
| without the `_delete_domain()` wait of our #1005 follow-up (KN, scratch branch 26eb9765) | hang, twice; unlisted, three snapshot volumes left; this is main's code path |
| without the domain-stopped handler's `cancel_start()` (K3, scratch branch 4c1281f3) | fails at once and removed, twice; kill and shutdown still cancel a start |

So K3 is a tested way out on 4.3, but it changes one hunk of ben's design on the stable branch only; that is ben's call
(C3.8 c), and the reply tells him. Not fixed here.

The shape review (round 2, GPT 6.3 Astra) says `shrink`, with three blocking points, all defects that main shares; I
reproduced each: (1) the hang above; (2) after 0124bd1b an exception reply is aborted right after `close()`, so with
default buffers a QubesException message above about 214 KiB arrives cut at 219264 bytes, on main too (release4.3
delivers it whole; 32 KiB arrive whole everywhere); (3) `async_shield()` returns before the shielded call finishes when
its caller is cancelled, identical on main. No round 3: the tree is not going to be sent, and points 2 and 3 have no fix
that keeps the branch equal to main. The open points are in `COUNCIL/REV-1045-BEN-20261218-backport/round-2/` with
RESPONSES.md. What would unblock it: ben fixes (or decides about) the domain-stopped cancellation on main, or tells us
to drop that hunk on 4.3 (K3), and says whether points 2 and 3 matter for R4.3; then the branch and its text are redone
from the final diff with a new shape round.

### Test results (bare-metal Qubes OS 4.3.2, AMD host, KSM off, only dom0 running at each session start)

- Unit (Fedora 41 container, 8 modules): the same 34 failures as release4.3 at every commit, none new; final tree 791
  tests. `test_011_call_cancelled_closes_connection`: FAIL on release4.3 plus the test only (no EOF within 1 s), ok on
  the branch, FAIL with 0124bd1b reverted.
- Lint: black clean at every commit; pylint fails at commits 2-5 (`too-many-lines` 3020-3033/3000, commit 5 also
  `inconsistent-return-statements`) and is 10.00 from our adjustment commit on; mypy clean. Intermediate-commit lint vs
  C4.7 is the price of keeping ben's commits as is (his request on #1005).
- Drop-to-removal times (`live/drop-to-removal-times.txt`): branch 0.24-0.70 s; #1045 5.6-9.2 s while starting or
  activating, 17.4-17.7 s waiting for the net qube (13.7 s on the Intel machine of #1045's proof); signed 4.3.55 leaves
  the preload of S8 running untracked with three volumes, twice, on this second machine too.
- Kill or shutdown during a start: cancels it; `qvm-start` fails at once with "Got empty response from qubesd" (4.3.55
  and #1045 complete the start). After a shutdown during a late start the qube kept running while `qvm-start` reported
  the error. A cancelled early start leaves the qube's `private-snap`, `root-snap` and `volatile` volumes until its next
  start and shutdown, which work (S10). Dropping a preload that is starting its net qube also cancels the net qube's
  start. A second client of the net qube came up normally (S5, S9).
- Plain, named disposables, app qube start and shutdown, late start failure: normal on all builds. Preload use (S6d)
  failed on this host with every package (`qubes.WaitForRunningSystem` fails in the template's disposables); the
  40000 MiB disposable of S6c starts here, so S6c isn't a failed start on this host.
- Not run: the integration tests in basic.py and dispvm.py (qubesd must stop on a shared host; incident of 17 Dec), main.
- PR text: `backport/pr-body.draft.md` and `pr-title.draft.txt` ("Backport startup cancellation from #867 to
  release4.3 [bug:mid]"), written by prose_writer.py (Claude Opus 5.5), two overclaims fixed by hand, style-check 0
  failures; not council-reviewed and not queued. If the maintainers ask for the set, regenerate it from the final diff
  and run the council.

## Proof folder for publishing

`proof-for-publish/QubesOS__qubes-core-admin__release4.3-startup-cancellation-backport/` (71 files, README by Claude
Opus 5.5; style-check `--kind issue`: 0 failures). No file matches the tracker's .gitignore apart from the
`!proofs/**/*.log` re-include. The lab host name was replaced by `dom0` in the session logs. The reply's PROOF_URL
points here.

## Lab use

amd1bm (bare metal, AMD, KSM off), three sessions under `/root/e2e/LOCK`, logged in `/root/e2e/SWAP.log`: 11:09:54-11:54:38
(signed 4.3.55, branch, #1045), 11:54:39-12:02:20 (the two test builds), 12:02:20-12:07:58 (S10/S9 on signed 4.3.55,
final branch, #1045). Load 0.14 at the start, no other qubes running at any session start. Each ended with signed
qubes-core-dom0 4.3.53 restored, `rpm -V` unchanged, no test qubes and no untracked domains left. qubesd was restarted at
each package swap and three times to recover from the hangs. No qubesd-stopped runs. perf3bm and perf2bm were not used.

## Style-check warnings and their answers

- Reply (`--kind reply` and `--kind comment`): 0 failures, 0 warnings.
- Proof README (`--kind issue`): 0 failures, 1 warning, `models-line`: this file is the proof page, where the per-step
  list belongs.
- PR draft (`--kind pr-body` with the title): 0 failures, 1 warning, S6 on the one-sentence disclosure, kept in its form.
- Commit messages: ours 0 warnings; cc245ae3 has two S6 warnings in ben's upstream text, kept verbatim.
- Branch (`--kind shape`): 0 failures, 8 warnings. size (105 lines): ben's set, the minimal fix is #1045. test-copy
  `qubes/tests/api.py`: test_011 repeats the request/read/assert lines every test of that class writes inline.
  test-copy `qubes/tests/integ/dispvm.py` and same-stmt `async_shield(` (4): ben's upstream code. old-tests (4 lines):
  ben's 9bb1f6d8 lets two shutdown-race tests in basic.py accept a cancelled start.

## Models (this lane's transcript: 183 assistant messages, all `claude-opus-5-5`, no refusal fallback)

| Step | Model |
|---|---|
| CI analysis, commit search, backport and conflict resolution, the transport test, scratch builds, unit and lint runs, live sessions, in-process checks, proof README, SUMMARY | Claude Opus 5.5 |
| Reply text (prose_writer, three versions) and PR draft (prose_writer) | Claude Opus 5.5 (writer card only) |
| Reply council rounds 1-3 (cut and reader) | GPT 6.3 Astra |
| Backport plan review (round 1) and shape review of tree d10aaec1 (round 2) | GPT 6.3 Astra |

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council
qubes-maintainer-review 2026-12-18T10:35Z; guide read: qubes-core-admin 2026-12-18T10:35Z (no compaction since).
