# PLAN: QubesOS/qubes-core-qubesdb#89 rework (code and text)

## Problem

The open PR #89 (one commit, 9 files, +581/-64, a 395-line test in the fix commit) bundles
memory zeroing, init_vchan() cleanup, -Wextra casts, new test infrastructure and one real defect.
Its code was written by Gemini 4 Carbon, so whatever ships must be written again in this lane.
Only one hunk changes what the daemon does on main: qubesdb_write() copies into the new value
buffer before it checks that malloc() returned one (the check came in 31038b5, "Fix an unchecked
malloc. Abort instead of dereferencing NULL.", placed after the memcpy()).

Effect of the other hunks on main ec6e829 (details in NOTES.md): zeroing touches only the daemon's
own freed heap (values were already zeroed, e6c1516); every failed init_vchan() in mainloop() makes
the daemon exit, so the reset state is never read; qubesdb_destroy() is called only by the fuzzer;
the casts exist only for the new test's -Wextra; the tests/ and %check infrastructure overlaps
open PR #80.

## Options

A. Withdraw #89: close it with a short comment, keep the analysis as a tracker note.
   + costs the maintainer nothing; matches C0.4 ("no minor hardening, theoretical fixes").
   - leaves the real ordering defect unfixed; the user asked (16 Dec) to bring submitted PRs to
     the standard, not to close them; the queue has no "close" kind, so this becomes a hold.

B. Narrow #89 to the qubesdb_write() ordering (recommended). One commit, one line moved:
   the memcpy() goes after the existing NULL check. Title and body change.
   + 1 insertion, 1 deletion in the one function that owns the state; reuses the existing check
     and message; reads in 30 seconds; completes what a maintainer-merged commit (31038b5) meant.
   + no overlap with #80 (tests) or #88 (its revision drops this line, its TRACKER-NOTES item 6).
   - impact is small: malloc() of at most 3072 bytes rarely fails on Linux; the daemon exits on
     failure either way, now with its message instead of SIGSEGV. The body says so.
   - no committed test: the repository has no unit-test target (guide section 3; CI only builds
     packages), and an allocation failure needs fault injection. Proof uses a scratch check.

C. Keep the behaviour of the whole head, rewrite every line, split the tests into their own commit.
   - ~580 lines for no visible effect; fails C0.4, C1.6 (one problem per PR), C3.1-C3.3, the
     test-ratio rule and the maintainers' "unfiltered LLM output" / duplication concern.

Maintainers' preference, with evidence: small single-purpose commits are what this repository
merges (guide section 5: median 1.5 commits per PR, half single-commit; #73 is a three-line
commit text); marmarek asked to split unrelated changes (#38); he warned that minor PRs cost
review time (qubes-vmm-xen#230); ben: "Less PRs, but more quality". Our #86 (zero-init struct
qdb_hdr) was merged after one small request, so a short obvious fix from us gets merged here.

## Plan for B

- Code: in qubesdb_write(), move `memcpy(db_entry->value, data, data_len);` from the `if (data_len)`
  branch to after the NULL check. For data_len 0 the copy is memcpy(strdup(""), data, 0) with a
  non-NULL data (both callers pass stack arrays), which is defined. Nothing else changes.
- Commit: `daemon: check the value allocation before copying into it` (repo style `daemon:`
  lowercase); body: what was wrong (31038b5 check after the copy) and the change. No issue line:
  no issue reports it; drop "Related to QubesOS/qubes-issues#11373" (that issue is about
  qubes.GetDate concurrency; nothing in B touches it).
- Tests: no test commit (no unit-test fixture in the repository). Scratch three-arm check, not
  committed: the real daemon sources with the fuzzer's vchan stubs and a malloc() that fails for
  one size, a vchan write of that size; base and reverted: SIGSEGV; fix: "malloc(3) failed", exit 1.
- Build as shipped: the daemon with its own `-Wall -Werror` (gcc, clang); RPMs for dom0 (fc41) and
  qube (fc44) from the branch; on a live Qubes OS 4.3.2 lab, in a throwaway qube: the same
  fault-injected write against the qube's real daemon (stock vs fix), and normal use (dom0 write
  reaches the qube, qube write reaches dom0, empty value, rm, watch, restart, shutdown).
- Text: title `daemon: check the value allocation before copying into it [bug:low]`; body by
  prose_writer.py from FACTS.md; testing fold with the decisive lines; proof page in a new folder
  `QubesOS__qubes-core-qubesdb__89-rev2`; disclosure sentence last.
- Queue kind pr-revision, force-push with lease over 26bc7ef; no reply (nobody asked).
- SUMMARY.md also tells the orchestrator that option A remains open if they prefer closing.

## Decision

Option B, after round 1 (openai/gpt-6.3-astra, 4 blocking points, answered in
round-1/RESPONSES.md). The critic preferred A, a hold. I rejected that because #89 is
already submitted and the user asked on 16 Dec for submitted PRs to be brought to the
standard. The cut takes the maintainer's review load from +581/-64 to +1/-1, and the fix
finishes a maintainer's own commit (31038b5). A stays open for the orchestrator in SUMMARY.md.
Added from round 1: a duplicate search over all pull heads; `make all`, the fuzz target
and RPM builds on base and fix; the two-tier testing fold.


# Scratch check output (gcc 13, clang 18)

```
== base: ec6e829 (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0)
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

== fix: 683d2ee (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0)
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
malloc(3) failed
write whose value allocation fails (2999 bytes): exit status 1

== fix reverted: 6b663b4 (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0)
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

== base: ec6e829 (Ubuntu clang version 18.1.3 (1ubuntu1))
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

== fix: 683d2ee (Ubuntu clang version 18.1.3 (1ubuntu1))
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
malloc(3) failed
write whose value allocation fails (2999 bytes): exit status 1

== fix reverted: 6b663b4 (Ubuntu clang version 18.1.3 (1ubuntu1))
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

```

# Builds

base ec6e829 and fix 683d2ee: rpmbuild qubes-db + qubes-db-dom0 (fc41) / qubes-db-vm (fc44) ok, make all ok, fuzz target with clang 19/22 ok, seed corpus run ok, on both.

# Round-1 responses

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
