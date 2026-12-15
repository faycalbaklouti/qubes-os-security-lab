# Responses, round 2 (patch), QubesOS/qubes-core-admin#1006

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (3 blocking), ai-gateway/gemini/gemini-4-neon
(5 blocking), anthropic/claude-opus-5-5 (1 blocking). All three chose option B, the limit in
`is_balance_req_significant()` without a timer, which the patch implements. The nine blocking points are five
findings: three are fixed, and two are rejected with the evidence below.

The branch is rebased onto main a9419362 and has two commits again: 1751c3fd (tests that pass on main) and
5750492f (the change and its own test), tree 18743312d30c6562438c5bf47d9beb432e4112a2.

`git diff --shortstat` against the base: before this round `2 files changed, 126 insertions(+), 1 deletion(-)`
(25 non-test lines added and 1 deleted, 101 test lines), after it `2 files changed, 149 insertions(+), 1
deletion(-)` (28 non-test lines added and 1 deleted, 121 test lines). The PR head it replaces has 1218 insertions
and 21 deletions. Each finding and its outcome (qubes-code-quality C3.8):

| Finding | Outcome | Where |
|---|---|---|
| A domain below its preferred memory that gets more is treated as surplus | (a) fixed in the owner: the condition in the existing loop got its second half. Without it a domain could stay below its preferred memory until the next report, which main doesn't allow. | 3 non-test lines more, and `test_004` |
| `0.0` as "never" is not checked | (d) rejected after a first fix that I took out again: it needs a monotonic clock below 5 s, which a host doesn't have when qmemman runs | no code |
| An empty request list starts the interval | rejected after a first fix that I took out again: it happens right after qmemman starts, and the effect is that the first surplus balance comes up to 5 s later | no code |
| The test module replaces the Xen bindings also where they exist | (a) fixed: the mock is installed only after an `ImportError` | test file only |
| Commit messages claim more than the code does | rewritten | no code |
| Tests assert that a recipient was written, not that it grew; a formula is restated; two patchers share a loop | fixed in the tests | test file only |

The non-test diff grew by 3 lines, all for the first finding. The test file grew by 20 lines; ben-grande asked on
this PR for the tests of today's behaviour as a commit of their own (logs/unit-arms-and-mutations.txt: five
mutations, each caught by one test).

I first fixed the second and third finding with a guard each (`and self.last_balance`, `if memset_reqs:`) and a
test each, which made the non-test diff 5 lines larger. Reading the tree again against C3.8, I took both out
before round 3. Neither failure was reproduced on a built package. One needs a state that a running host doesn't reach, and the
other has no effect beyond the delay the change is about:

- The unset time. `time.monotonic()` counts from boot. On our two bare-metal Qubes OS 4.3.2 hosts the journal
  shows the first start of qubes-qmemman 18.1 s and 18.6 s after boot. With `0.0`, the limit can only skip a
  balance during the first 5 s of uptime. The test that showed it set the mocked clock to 1.0. The reset in
  `del_domain()` works the same way: `0.0` is longer ago than the interval.
- The empty request list. `balance()` returns no request only when no domain has reported its memory use or
  every domain is marked as not responding. dom0 is in the list and reports, so this is the moment right after
  qmemman starts: it balances once when it has read the domain list, before it has read any report. With the
  time recorded there, the first surplus balance comes up to 5 s later. A domain below its preferred memory is
  not delayed. That is the delay the change accepts everywhere, so it is not a failure that needs a branch.

Round 3 gets this as an open question: if a critic shows harm from either on a running system, the guard comes
back.

## Blocking points

| Critic | Point | Answer |
|---|---|---|
| GPT B1, Opus B1, Neon B1 | Only a cut down to preferred memory ends "surplus only". An increase for a domain below its preferred memory by 15 MiB or less, or with an unknown target, is skipped inside the interval, although main applies it | Fixed in the loop that already computes `pref`: `if (mem_change > 0 and last_target < pref) or (mem_change < 0 and memset <= pref): surplus_only = False`. I took Opus's strict `<`: a domain exactly at its preferred memory that receives surplus is the case the limit is for. `test_004_domain_slightly_below_pref` runs GPT's case (every domain limited to 400 MiB, one target 10 MiB below) and the unknown target (`last_target == 0`) inside the interval; with the first half of the condition removed it fails (`1 not found in []`). |
| Neon B2 (Opus, non-blocking) | `self.last_balance = 0.0` means "never", but the subtraction does not check that, so nothing is balanced during the first 5 s after boot | Rejected, outcome (d), after a first fix that I removed again (see above). The case needs a balance in the first 5 s of uptime; qmemman first starts 18 s after boot on both hosts I checked, and a surplus balance that waits until second 5 harms nobody. The attribute's comment no longer says "0.0 if there is none". |
| GPT B2, Neon B3 | An empty request list sets `last_balance` and delays the next real balance | Rejected after a first fix that I removed again (see above). My round-1 answer had promised that empty requests leave the time alone; this answer replaces it. The case is real right after qmemman starts, and its whole effect is a first surplus balance up to 5 s later. A branch and a test for that would be more code than the delay is worth. |
| Neon B4 (Opus, non-blocking) | `patch.dict("sys.modules", ...)` replaces the Xen bindings on dom0 too and drops `qubes.qmemman.systemstate` from `sys.modules` on exit | Fixed: the test module first tries `import xen.lowlevel` and installs a mock for `xen` and `xen.lowlevel` only after an `ImportError`. On a system with the bindings nothing is replaced, and the module stays imported. |
| GPT B3, Neon B5 | Both commit messages: universal claims that the code does not keep, a possessive on a program name, long sentences, a semicolon | Both rewritten (round3/commit-message-1.txt, round3/commit-message-2.txt). Commit 1: subject `tests: cover SystemState.do_balance()`, two sentences with active verbs. Commit 2 opens with the problem ("qmemman can make idle qubes balloon up and down several times a second"), explains why the threshold doesn't stop it, and then says what is limited and what is decided as before: a request that gives memory to a domain below its preferred memory, one that takes all the surplus of a domain, and the first one after a domain is removed. It no longer says that every update is reported or that every domain gets a target. The low-Xen-memory early return is untouched code above the new check, so the message doesn't list it. `style-check --kind commit-msg`: 0 failures, 0 warnings on both. |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| The clock mock depends on the order of two patchers | Fixed: two separate patchers, each with its cleanup. |
| `test_002` and `test_003` don't assert that the recipient's target grew; don't pin the order of equal recipients | Fixed: both save the target and assert that it grew; `test_000`, `test_005` and `test_010` use `assertCountEqual`. `test_001` and `test_002` keep the order where the donor comes first. |
| The shared writer runs `mem_info()` on every skipped request | Kept, and measured in the live run: CPU time of qmemmand per window with and without the change (FACTS.md). No cache is added. |
| Five seconds is provisional until the installed-package comparison | The model replay with the final code is in logs/replay-11121.md (15 balances instead of 337 at 5 s). The live comparison is in the proof folder. |
| Commit 1 body mixes four outcomes and subjects | Rewritten, see above. |
| Commit 2 opens with normal operation; "several times a second" lacks its workload; semicolon | Rewritten: the problem first, then the mechanism, then the interval. "Can" marks that it depends on the host. |
| Keep the subjects' forms, the `tests:` prefix and the bare issue line | Kept. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| Use `float("-inf")` for "never" | Not taken: `0.0` is longer ago than the interval on any running host (see Neon B2), and the module's other unset time, `DomainState.reserved`, is `0.0` too. |
| `sys.modules` handling | Fixed, see Neon B4. |
| `self.time` assigned twice | Fixed, see GPT. |
| `int(1.3 * 400 * 1024)` restates the formula | Fixed: the tests ask `qubes.qmemman.algo.pref_mem()` through one small helper with two callers. |
| Comma splice in the code comment | Fixed: "Every meminfo update changes each domain's share. Don't move surplus back and forth on every one." |
| Commit 1 subject has a possessive on a program name | Fixed. |
| Commit 2 body: general claim from one host's log; the threshold is not explained; semicolon; hidden agent in the last sentence | Rewritten, see GPT B3. The last sentence is "Update qmemman-avail-mem also when a balance is skipped." |
| Name the fixed exemption in the commit body | Done: "one that gives memory to a domain below its preferred memory". |
| The test ratio will draw a WARN | It does (round3/style-check-shape.txt). The sentence for the lane note: ben-grande asked on this PR for a commit with tests of the behaviour before the change, and that commit is 108 of the 121 test lines. |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| The two patchers in `setUp()` | Fixed, see GPT. |
| No test for low Xen free memory inside the interval | Not added. That early return is above the new check and unchanged, and the commit message no longer claims it. A test would hold a line this commit doesn't touch. |
| `do-not-membalance` on the host would break the tests | Rejected: that file is a manual debug switch in dom0's runtime directory, and the unit tests run in CI containers. A patch for it would guard a hypothetical caller (C3.8 (d)). |
| The file handle is called `f` | Fixed: `file`, as in `systemstate.py`. |
| Full CI commands, the live run, the release4.3 check and the WARN sentence before pushing | Done: logs/ci-commands.txt (the same 50 container failures on main and on the branch, 6 more tests pass; black, pylint and mypy as on main). Both commits cherry-pick onto v4.3.53 and release4.3 without conflict. The live run is in the proof folder. |
