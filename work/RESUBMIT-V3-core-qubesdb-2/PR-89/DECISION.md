# QubesOS/qubes-core-qubesdb#89: rewrite, narrowed to the allocation check in qubesdb_write()

Head read: 26bc7ef913453ddc8dfcb338031f9e4edf47df81 (one commit, 9 files, +581/-64; the 395-line
test sits in the fix commit). No comments, no reviews, no labels (snapshot 2026-12-16T06:16Z).
Base: main ec6e82998c4a86d99ad7bd0ba1173a75c0029ba9.

## Why not keep

- The code of 26bc7ef was written by Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json,
  DEEP-ATTRIB: 208 of its 329 added lines, session ses_d9bcb358cffeGlD4mPj4xPMRqu). It can't ship.
- It bundles seven changes in one commit with its test. Only one of them changes what the daemon
  does on main (details in ../NOTES.md and ../TRACKER-NOTES.md). The rest either had no observed
  effect (zeroing the daemon's own freed heap, init_vchan() state that is never read because the
  daemon exits, a destructor only the fuzzer calls), served only the new test's -Wextra, or overlaps
  open PR #80 (tests in RPM builds).
- Our own earlier review (RESUBMIT-CODE-core-qubesdb-w2, openai/gpt-6.3-astra, 15 Dec) reached
  the same "rewrite required". It wrote no code, so nothing from it is reused.

## What ships

Owner: qubesdb_write() in daemon/db-core.c, which allocates and fills an entry's value. The copy
moves below the existing allocation check that 31038b5 (Demi Marie Obenour, "Fix an unchecked
malloc. Abort instead of dereferencing NULL.") added after it. Every line was written in this
lane by anthropic/claude-opus-5-5. Nothing is reused from earlier lanes.

- commit a5393e4ff6768b747bf00e8eb4da7cc5eae588f8, tree 45e5eb1ecf3ff3a283d5b2a85af6dfe5893da33e
- `git diff --shortstat main`: before (26bc7ef) 9 files changed, 581 insertions(+), 64 deletions(-);
  after: 1 file changed, 1 insertion(+), 1 deletion(-)
- no test commit: the repository has no unit-test target and its CI only builds packages (guide
  section 3). A test for an allocation failure needs fault injection, which a maintainer would have
  to carry for a one-line move. The three-arm check lives on the proof page instead.
- title changes; no issue line (no issue reports this; the old "Related to qubes-issues#11373" was
  wrong for this code); no reply (nobody asked).

## Alternative left to the orchestrator

Both council critics (plan and patch rounds, openai/gpt-6.3-astra) preferred holding #89 or closing
it, because no user reported the crash. I kept it as a revision because the user asked on 16 Dec
for already-submitted PRs to be brought to the current standard. The revision cuts review cost to
one line and completes a maintainer's own fix. If the orchestrator prefers closing #89, the
analysis stays in TRACKER-NOTES.md and nothing else is needed.
