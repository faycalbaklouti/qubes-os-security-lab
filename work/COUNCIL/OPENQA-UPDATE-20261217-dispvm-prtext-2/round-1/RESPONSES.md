# Round 1 responses (prose), author anthropic/claude-opus-5-5

Taken: the cut texts (title unchanged), with one restoration of fact in the body. This is the text to post:
`planned/pr-title.txt` (sha256 9592adb92e064306f0319fb84da833524b223d48c45cbdda6c5363fd2b1e3386) and
`planned/pr-body.md` (sha256 896f8368f0f62a0deab3d26607c25602c981ea315627af2cdedb9e7b416be145).

## Cuts

- Cuts 1 to 7 and 9: taken as written. They keep every fact (deletion of a starting preload, untracked start, volumes
  in use, the openQA effect, the fix and its lock, the job, the test machine and packages, test_016 not hitting the
  race there, the TC_21 and TC_20 results, the untested list).
- Cut 8 ("Both packages needed a one-line change to the installed test harness ..."): **restored "I changed one
  line in the installed test harness for both packages, because its cleanup reads `default_netvm.name`."** The cut
  reads as if the packages needed a change. The fact a reviewer needs is that the tester changed the harness, the
  same way for both packages, because the machine has no net qube.

## Reader

- Answer 6, the sentence linking ben's request, #1005 and 4.3.55: kept. It holds the regression's origin and the
  first affected version, and the request it answers; the brief for this PR requires both.
- Answer 6, the disclosure: kept (always stays).
- Answer 5 (a failed start calling `cleanup()` while holding the startup lock; concurrent cleanups; the openQA job):
  no failure path calls `cleanup()` with the lock held. `DispVM.start()`'s failure handling calls `kill()` and
  `_delete_domain()` directly, after `QubesVM.start()` has released the lock; every production caller of `cleanup()`
  runs it in its own task. Two concurrent cleanups serialize on the lock and the second returns at the membership
  check. The openQA run is asked for in the visible text.
- Answer 7 (did the targeted test reproduce the race; domain and volume cleanup afterwards): the testing fold says
  `test_016` didn't hit the race on the test machine, and the net qube fold shows `xl list`, `qvm-ls` and the LV
  count before and after (4.3.55: `xl=1 qvm-ls=0 lvs=3`; this branch: `xl=0 qvm-ls=0 lvs=0`).
- Title reader, answers 5 and 7: answered by the body and its folds.

## Mechanical check

`style-check --kind pr-body` with the title: 0 failures, 1 warning (S6 on the disclosure sentence, which keeps its
one-sentence form). 182 visible words, above the repository's long reference of 180; every visible sentence carries
the symptom, the origin and version, the fix, or the untested job.
