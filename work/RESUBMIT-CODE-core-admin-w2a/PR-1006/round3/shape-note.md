# Shape note: QubesOS/qubes-core-admin#1006, tree 18743312d30c6562438c5bf47d9beb432e4112a2

Two commits on main a9419362: 1751c3fd (`tests: cover SystemState.do_balance()`, 108 test lines, passes on
main) and 5750492f (`Limit how often qmemman moves surplus memory`, 28 added and 1 deleted line in
`qubes/qmemman/systemstate.py`, 13 test lines). `git diff --shortstat` against the base:
`2 files changed, 149 insertions(+), 1 deletion(-)`. The PR head it replaces has 1218 insertions and 21
deletions in three files.

Owner: `SystemState.is_balance_req_significant()` decides whether `do_balance()` applies a computed request
("so that we do not trash with small adjustments"); `do_balance()` is its only caller.
Existing code that does part of the job: the loop in that function already computes each domain's change and
preferred memory, and the new condition sits in it. The lines that write `qmemman-avail-mem` at the end of
`do_balance()` became `write_avail_mem()`, because a skipped balance now writes the file too (two callers).
Sibling code: `DomainState.reserved` is the module's other `time.monotonic()` value. ben-grande's fix for
paused qubes (d9fb6670) waits for the next balance and has no timer.
Places this patch changes: `SystemState.__init__()`, `del_domain()`, `is_balance_req_significant()`,
`do_balance()`, one constant, and one new test class in `qubes/tests/qmemman.py`.

Counts in `qubes/qmemman/systemstate.py` (qubes-code-quality C3.7), on base and on head:

| expression | base | head | reason when larger |
|---|---|---|---|
| `time.monotonic()` compared with a stored time | 1 | 2 | the new limit |
| calls of `algo.pref_mem()` | 5 | 5 | |
| calls of `algo.mem_info()` (the available-memory value) | 1 | 1 | |
| writes of the available-memory file | 1 | 1 | moved into `write_avail_mem()`, not copied |
| loops over the request list | 5 | 5 | |

In `qubes/tests/qmemman.py`: test classes 1 on base, 2 on head; `setUp()` 0 on base, 1 on head. The existing
class tests `qubes/qmemman/algo.py` with plain domain objects and has no `setUp()`. `do_balance()` needs fake
`xc` and `xs` objects and a clock, which is the new class's `setUp()`. It reuses the module's
`construct_dominfo()`.

`style-check --kind shape --tests-requested`: 0 failures, 1 warning. The warning is `test-ratio`: 84 test code
lines for 15 non-test code lines. Reason: ben-grande asked on this PR for a commit with tests of the behaviour
before the change ("one for the tests before your change"), and that commit is 108 of the 121 added test lines.
29 changed non-test code lines, below the 30 that need a written reason.

Taken out before this round, after a first fix (round-2 answers): a truth test of the stored time
(`and self.last_balance`) and a guard for an empty request list (`if memset_reqs:`), each with its test.

Not in the tree on purpose: a timer that replays a skipped balance, and a change of the significance formula
(PLAN.md, options A and C).
