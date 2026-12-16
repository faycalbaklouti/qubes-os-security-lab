# RESUBMIT-V3-gui-daemon-3: summary

Lane run on Claude Opus 5.5 (Fable unavailable at start, family.note), 16 Dec 2026. Upstream `main` 4d8c2519 (5 Dec, unchanged). Nobody had commented on or reviewed either PR (GitHub snapshot 2026-12-16T06:16:18Z), so neither item has a reply_file.

| PR | keep or rewrite | commits | diff before and after (`git diff --shortstat origin/main`) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#197](https://github.com/QubesOS/qubes-gui-daemon/pull/197) `[perf:low]` | **withdraw** (close with one comment, push nothing) | none pushed (a reduced revision `ef0757c3`, tree `d62ec930`, kept in the tracker only) | before: 6 files, 525+ 8-; after: nothing pushed (the reduced revision would be 2 files, 50+ 7-) | reduced revision: `make all` 12 `-Werror` calls, 0 warnings; black OK; 9/9 Python tests; same `qubes-guid` sha256 as the tested head; out-of-tree model 6/6 on Xen and socket | hardware run of 12 Dec: tracker `proofs/QubesOS__qubes-gui-daemon__197` @ 7f9fa27d; revision folder `proof-for-publish/QubesOS__qubes-gui-daemon__197-revision` | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-3-PR-197.json` (`pr-withdraw`) |
| [#199](https://github.com/QubesOS/qubes-gui-daemon/pull/199) `[bug:low]` | **rewrite by removal** (fix kept, the C harness, its Makefile target and the unrelated cleanup flip removed; code written again in this lane) | 1 (the fix; the tests are removed, so there is no test commit): `c7ffe6da`, tree `245befb5`, shape round 3: ship | before: 3 files, 247+ 7-; after: 1 file, 11+ 2- | `make all` 12 `-Werror` calls, 0 warnings, black OK, 9/9 Python tests on `main` and the branch; the PR's old stub test, out of tree: no-privcmd FAIL on `main`, PASS on the branch | `proof-for-publish/QubesOS__qubes-gui-daemon__199-revision` (hardware run of 15 Dec reused: its RPM's `shmoverride.so` has the same code sections as an RPM of this commit) | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-3-PR-199.json` (`pr-revision`) |

Details: `PR-197/DECISION.md`, `PR-199/DECISION.md`, the plans, fact sheets, push notes and `NOTES.md`. Tracker notes for what stayed out: `TRACKER-NOTES.md` (the shmoverride cleanup inversion; the untested closed-vchan path of #197).

## Decisions in one line each

- #197: withdraw. It removes about one event-channel interrupt per pointer move in dom0's `qubes-guid` (3073, 3100, 2997 down to 0 for 3000 moves), but nobody reported a problem and CPU, latency and power were not measured. The smallest form still changes the send path for every qube, including what happens on a closed vchan. Three critiques chose withdrawal (this lane's GPT 6.3 Astra in rounds 1 and 2, lane w2a's GPT 6.3 Astra and Gemini 4 Neon), as for qubes-core-admin#1007 today. The reduced revision stays in the tracker.
- #199: keep the fix, remove the C stub harness, its `make check` target and the cleanup-path flip, which is a second change (tracker note 1). Code written again here, because lane w2b's transcript is not readable. The 15 Dec hardware run is reused: the RPM it installed has the same `shmoverride.so` code sections as an RPM of this commit, and `main`'s differ.

## Models (from this lane's transcript: all 424 assistant messages on anthropic/claude-opus-5-5; and from the council records)

| Step | #197 | #199 |
|---|---|---|
| finding | unknown (RESUBMIT-ATTRIB) | unknown (RESUBMIT-ATTRIB) |
| code | the PR's patch: Claude Opus 5.5; nothing ships | Claude Opus 5.5 (original); revision written again here by Claude Opus 5.5 |
| verification | Claude Opus 5.5 (L2-e2e-gui, 12 Dec); builds, binary identity and model run here, Claude Opus 5.5 | Claude Opus 5.5 (hardware run by lane w2b, 15 Dec, reused); builds, RPM section comparison, stub test here, Claude Opus 5.5 |
| review | GPT 6.3 Astra (plan rounds 1-2, comment round 1); earlier: GPT 6.3 Astra, Gemini 4 Neon (w2a) | GPT 6.3 Astra (plan 1, patch 2, shape 3 'ship', prose cut 1) |
| text | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra | Claude Opus 5.5 (prose_writer.py), cut by GPT 6.3 Astra |
| kind judgement | perf:low; withdrawal by Claude Opus 5.5, chosen also by the critics | bug:low by Claude Opus 5.5; GPT 6.3 Astra agreed |

No refusal fallback answered any step of this lane.

## Council records (lab host COUNCIL/)

- RESUBMIT-V3-gui-daemon-3-PR-197: round 1 plan (blocking, answered: decision changed to withdraw), round 2 plan (clean). RESUBMIT-V3-gui-daemon-3-PR-197-body round 1 reply cut (clean). There is no shape round, because no tree ships.
- RESUBMIT-V3-gui-daemon-3-PR-199: round 1 plan (blocking, answered), round 2 patch (blocking, answered: folds added, no code change), round 3 shape on tree 245befb58f4fb415eacfd8cf6a711fba9ff1785a: ship. RESUBMIT-V3-gui-daemon-3-PR-199-body round 1 prose cut, body and title (clean).

## style-check WARNs, one sentence each

- #197 commit (kept in the tracker only): `gui-common:` prefix not in the checker's list. This file's history uses it (Vincent Penquerc'h, "gui-common: fix prototypes for functions with no parameters").
- #197 comment: 3 WARNs on the disclosure sentence (length, two semicolons). It is the required parenthesised list of steps and models.
- #197 revision README: 1 WARN (identifier density on a line naming the commit and tree). A reader needs those ids.
- #199 shape: same-stmt `#ifdef XENCTRL_HAS_XC_INTERFACE`. The guard needs the pair for the pointer and int handle APIs, like the file's three existing tests, and the shape round accepted it.
- #199 body: the lead names `/dev/xen/privcmd`, which is the symptom itself. Two W11 identifier-density lines name the library, its log line and the changed function, which the package maintainer needs.
- #199 proof README: the lead names the device, and 3 identifier-density lines name commits, the CI image and the session. They point the reader to the files.

## Open points for the orchestrator

- #197: withdrawal is a judgement against keeping a submitted PR. If you want a revision instead, the reduced one is ready (commit `ef0757c3`, tree `d62ec930`, same binary as the tested head). It would still need its own patch and shape rounds, and a live test of a full ring and of a closed vchan.
- #199: the two embedded screenshots show the run's arm tag (`w2bmain-noprivcmd`, `w2b199-noprivcmd`) in Xephyr's window title. They are real captures and were not edited. Replacing them would need a new hardware run.
- aws3 and aws4 didn't answer SSH (connect timeout) during this lane, so every build ran in podman on aws2, and no VM or qube was started.
