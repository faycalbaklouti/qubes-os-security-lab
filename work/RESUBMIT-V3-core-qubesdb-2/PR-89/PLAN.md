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
