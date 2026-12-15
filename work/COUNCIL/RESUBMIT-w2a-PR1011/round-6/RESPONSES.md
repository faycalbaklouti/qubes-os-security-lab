# Round 6 (shape), RESUBMIT-w2a-PR1011: answers

Written on 15 Dec 2026 by Claude Opus 5.5, the lane's writer while Fable 5.2 access is constrained. The two
removals below were made at 17:04 UTC by Claude Opus 5.5 (attempt 11); this file was written in the next session,
after the provider errors that ended attempt 11.

Round 6 judged commit e51692485d422679e2ef08e8e1caf94aca1392b7, tree 6ac8737048fed14eda851b9e87b47ac9f9fced37.
Result: blocking, 3 valid critiques, 2 blocking points (GPT 6.3 Astra and Gemini 4 Neon "shrink", Gemini 4 Carbon
"ship"). Both blocking points are removals and both are taken.

`git diff --shortstat a9419362` before this round: `2 files changed, 51 insertions(+)`; after:
`2 files changed, 45 insertions(+)` (22 lines in `qubes/vm/mix/net.py`, 23 in its test file). New commit
1f6843f5458b47e92507bd8658e406ee0364c9f3, tree 1639582a813d90a49a97c4634d232844aa784698, same parent a9419362,
same commit message (`git diff e5169248 1f6843f5`: 1 insertion, 7 deletions).

## GPT 6.3 Astra

Blocking: the test builds and registers a new qube although `setup_netvms()` already registers `self.nonetvm`,
which inherits `app.default_netvm` (netvm1). Fixed in the owner (a). The test now says `other = self.nonetvm`;
the five lines that built, registered and closed a separate qube are gone, and all six event calls stay. Checked
in the fixture: `nonetvm` is created without `netvm=None`, `setup_netvms()` sets `app.default_netvm =
self.netvm1` and registers it in `app.domains`, and `cleanup_netvms()` closes it, so it is one of
`netvm1.connected_vms` and needs no cleanup of its own. This is also qubes-code-quality C3.7 for tests: shared
setup comes from the existing fixture.

Non-blocking points (smallest fix, owner, existing helpers, test scope, public behaviour): each says to keep what
the diff does. Agreed, no change.

## Gemini 4 Neon

Blocking: the two-line comment above the condition ("is_halted(), not is_running(): a paused or halting qube still
has its address") states a wrong contrast. Confirmed from the code on main: `QubesVM.is_running()` is documented
there as "This is not the same as ``Running`` power state, it only means the qube has a libvirt ID"
(`qubes/vm/qubesvm.py:3065-3083`), so a paused or halting qube is running in that sense too. The comment gave a
reason that isn't the reason. Fixed in the owner (a): the comment is deleted, the code is unchanged. Python's
`ast.dump` of `qubes/vm/mix/net.py` is the same at e5169248 and at 1f6843f5, and the same for the two v4.3.53
backports (PR-1011/logs/ast-equivalence-r6.txt). With no comment the condition says what it checks; `is_halted()`
is the predicate the repository uses for "not halted" elsewhere (Carbon's answer 3 lists the callers).

Non-blocking 1, the last call of the test (a qube without a netvm) exercises only the early return: rejected (d is
not the case, the call tests a behaviour). Without the early return every qube without a netvm fails to start,
which includes net qubes such as sys-net: the mutation "a qube without a netvm is not skipped" fails the test on
exactly that call with `AttributeError: 'NoneType' object has no attribute 'connected_vms'`
(PR-1011/logs/unit-arms-and-mutations-r6.txt). GPT 6.3 Astra (test scope) and Gemini 4 Carbon (answer 4) asked to
keep it.

Non-blocking 2, reuse `self.nonetvm`: done, see GPT 6.3 Astra.

## Gemini 4 Carbon

Verdict ship, no blocking point.

Non-blocking, the comment's rationale: done together with Neon's blocking point. Carbon's condition ("only if the
commit is modified for another reason") holds, because the commit changed for GPT's point anyway.

Carbon's answer 3 preferred a separate qube over `self.nonetvm` because the fixture's name means "provides no
network" in `test_142_netvm_netvm`, and because `self.get_vm()` can't run after `setup_netvms()` replaced
`app.domains`. The reuse doesn't call `get_vm()` after `setup_netvms()`; it only reads the attribute. The name is
the fixture's, and the test's own variable `other` says its role. Two of three critics asked for the reuse (GPT 6.3
Astra blocking, Gemini 4 Neon non-blocking), and the code skill's C3.7 decides for the existing fixture.

## Checks of the new commit (15 Dec 17:10 to 17:15 UTC, test container on aws2)

- Unit arms and the seven mutations (PR-1011/logs/unit-arms-and-mutations-r6.txt): the new test fails on main's
  `qubes/vm/mix/net.py` ("QubesVMError not raised"), passes with the commit (14 passed, 1 skipped in the module),
  fails again after `git revert`, and each mutation fails it.
- CI's commands: `./run-tests` 1073 passed, 14 failed and 36 errors; the 50 failing or erroring tests are the same
  set as on main a9419362 (container storage tests). black, pylint (10.00/10, no message) and mypy as on main.
- Cherry-picks onto v4.3.53 and onto release4.3 d092db8b: clean, the same added lines.

`style-check --kind shape` on the new tree and the commit-message check are in round 7's inputs. The next round is
shape round 7 on tree 1639582a813d90a49a97c4634d232844aa784698.
