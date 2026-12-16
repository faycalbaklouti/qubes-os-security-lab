# Round 1 (plan) responses, author anthropic/claude-opus-5-5

## BLOCKING

1. "B does not establish that this fix qualifies for submission; hold (option A)."
   Rejected, with the hold kept open for the orchestrator. C0.2/C0.4 decide whether a *new*
   item is sent. #89 was already submitted on 11 Dec, and the user decided on 16 Dec: "we want
   all already submitted brought to the same standard, no pacing on that". The orchestrator's
   brief lists #89 for this rework and allows only pr-revision or pr-keep. The maintainer's
   review cost is set by what sits on the branch. B cuts it from +581/-64 in 9 files to +1/-1 in
   one function. A would cut it to zero but leave a defect that a maintainer set out to fix:
   Demi Marie Obenour (ITL) wrote 31038b5, "Fix an unchecked malloc. Abort instead of
   dereferencing NULL.", and the copy before that check defeats it. That commit is the
   project's own evidence that it wants this path to abort cleanly. The scratch check shows the
   crash on base and the message plus exit 1 with the fix (scratch/alloc_check.out). SUMMARY.md
   and the queue item's notes tell the orchestrator that closing #89 (option A) is the
   alternative, so the choice stays with the orchestrator.

2. "Duplicate check assumes the #88 revision replaced the published code; heads 76-88 miss
   older and closed items."
   Fixed. All pull heads (refs/pull/*/head, #1-#89, open, closed and merged) were fetched and
   diffed against their merge base for a change to `memcpy(db_entry->value`. Only #26 and #32
   match, and both are 2018 branches based on 1483c29, older than 31038b5: they show the
   pre-check code, not a fix. `git log --all -S'memcpy(db_entry->value'` finds only the initial
   commit 28f9f9e. #88's published head is now f1716f16 with tree f8f46463 (the revision was
   pushed on 16 Dec 07:25 +0100). Its db-core.c hunk only adds size accounting and leaves the
   copy where it is, so the published #88 does not contain this fix.

3. "Verification omits make all, the fuzz target, other targets and Windows."
   Fixed. In Fedora 41 and Fedora 44 containers, for base ec6e829 and the fix: rpmbuild of
   qubes-db.spec plus qubes-db-dom0.spec (fc41) or qubes-db-vm.spec (fc44), spec generated with
   qubes-builderv2's generate-spec (the spec's %build runs make all); a plain `make all`; and
   `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz db-daemon_fuzzer`
   with a seed-corpus run (build/out/*/). Not covered here and recorded as such: Debian,
   Arch and Ubuntu packages and the Windows build, which upstream CI builds. The change is one
   line moved inside a function that has no `_WIN32` branch.

4. "Testing fold conflates the two evidence levels."
   Accepted. The body gets the bold `<details><summary><strong>Testing and verification</strong>`
   spoiler with where it ran, the injected failure, before/after, normal use, limits and the
   proof link, and below it plain folds with only the decisive command and output lines per run.
   FACTS.md places each fact (V/T/F/P) for prose_writer.py.

## NON-BLOCKING

1. Placement in qubesdb_write() after the existing check: kept as is; no new condition or helper.
2. C excluded: accepted; the other parts stay out of the PR and go to a tracker note
   (TRACKER-NOTES.md in the lane dir).
3. No committed fault-injection framework: accepted. The scratch check reuses the fuzzer's vchan
   stubs (fuzz/db-daemon_fuzzer.c), logs which allocation it refused ("injected: malloc(2999)
   returns NULL"), and has base, fix and fix-reverted arms under gcc 13 and clang 18. The live
   run keeps the injected failure apart from normal use, and normal use includes a restart of
   the qube's qubes-db, which resyncs from dom0 through the other caller
   (handle_vchan_multiread_resp()).
4. "Only one hunk changes what the daemon does" wording: accepted; NOTES.md and FACTS.md say
   the allocation check is the only proposed change that addresses the failed value allocation,
   and the other parts had no observed effect.
5. Unmeasured frequency and predicted result: accepted. The texts drop "rarely fails" and state
   the observed signal, message and exit status only in the verification part.
6. Inference from #86: accepted; deleted. #38 and #73 are cited for scope and commit style.
7. Subject and title: kept, `[bug:low]` only on the title (the orchestrator's priority); commit
   body cites 31038b5; no GetDate issue line.
8. Proof page and disclosure: accepted; the proof page is new (`...__89-rev2`) and lists the
   runs; the per-step model table is added by the pipeline from the item's `models` field.
9. Revision mechanics: accepted; push.md re-reads the live head before the force-push with
   lease, the signed tree must equal the shape-reviewed tree, no reply.

Decision: option B (recorded at the end of PLAN.md), with A left to the orchestrator.
