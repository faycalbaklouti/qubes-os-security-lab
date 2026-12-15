# Line-by-line review of commit d66a54e6 "api/internal: drop expired firewall rules on resume"

Reviewer: judge JQ-EXP-U27-ver (senpi child st_01a27402, anthropic/claude-opus-5-5). I did not write the commit or the PR text.
Read against QubesOS/qubes-core-admin `main` e4f81ba1 (still the head of `main` at 10:1x UTC, 14 Dec: compare e4f81ba1...main is identical)
through the GitHub API: `qubes/api/internal.py`, `qubes/firewall.py`, `qubes/vm/mix/net.py`. Verdict: pass, no change requested.

## qubes/api/internal.py (hook in `suspend_post()`, between reading PREVIOUSLY_PAUSED and the resume loop)

- Placement: before `coros = []` and the resume loop, so expired rules leave the net qube's QubesDB before any qube runs
  again. The write to a still-paused firewall qube queues in dom0 (the verifier checked this live with an 82-rule client).
- `for vm in self.app.domains:` and the two `isinstance` lines: identical to the three neighbouring loops (main lines
  320-323 in `suspend_pre`, 409-412 and 423-426 in `suspend_post`). They skip dom0 and remote qubes.
- `vm.firewall`: the lazy `NetVMMixin` property (`qubes/vm/mix/net.py` line 777). The first resume makes qubesd load every
  qube's `firewall.xml`, which marmarek called fine on #999 ("always load firewall on domain load"). One small XML parse
  per qube.
- `any(rule.expire for rule in vm.firewall.rules)`: the same truthiness test `save()` uses (`firewall.py` line 526). Rules
  that expired but are still in memory also match; that only means one more harmless save.
- `vm.firewall.save()`: public API. It skips expired rules (`firewall.py` 525-528), fires `firewall-changed`, which runs
  `on_firewall_changed` -> `netvm.reload_firewall_for_vm()` when the qube runs and has a net qube (`net.py` 757-762, 502);
  `qdb_entries()` skips expired rules too (`firewall.py` 572-574); and it re-arms `call_later` for the nearest valid end
  (554-560). It does not use `_expire_rules()`, which #999 rewrites, so the two PRs don't interact.
- `except Exception as e:  # pylint: disable=broad-except` with `vm.log.warning(...)`: the same suppression `suspend_pre` uses
  (main line 378). Justified here: a broken `firewall.xml` raises lxml errors and a failed write raises QubesException, and
  neither may abort SuspendPost and leave every qube paused. Live: a truncated `firewall.xml` gave one warning and the
  resume went on (`runs/final-patched-labB/journal-qubesd-firewall.txt` in the proof).
- The comment is accurate: `call_later` runs on the loop's monotonic clock, which does not advance during S3.

## qubes/tests/api_internal.py

- `create_mockvm()` gets `firewall=mock.Mock(rules=[])`: the test helper is fixed instead of adding a `getattr` to production
  code (the first form did that; the maintainers ask for the test-side fix).
- `test_002_suspend_post_expire_firewall_rules`: `save()` once for the qube with an expiring rule, never for the other, and
  before `resume()`. Fails on `main` and on #999's head, passes with the fix on `main`, v4.3.53 and #999's head (verifier's
  `checks/build.log`, arms 1-5). The name does not clash (5 tests run in the module).

## Commit message and applicability

- Subject 51 characters, the body says why. No `Fixes`/`Related to` line: no issue exists, the PR is the report (ben's
  steer: the PR carries the explanation). Author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, the usual
  `Co-authored-by` trailer. The commit in the verifier's bundle is unsigned.
- `git apply --check` of the patch (judge, 10:1x UTC, the two files fetched at each ref, no clone): `main` clean, v4.3.53 clean
  (offset -39), `release4.3` clean (offset -29). `release4.3` and `main` have diverged, so the release-branch claim in the
  verifier's planned text was unproven until this check.

## Nits, not worth a revision of tested code

- `str(e)` inside %-formatting is redundant.
- The old monotonic timer still fires later and rewrites the same rules once (the patched run's `qdbwatch.log` at +201 s
  after the wake-up, entries renumbered). Harmless, and the same as any other `save()`.

## A more general fix?

A capped or wall-clock re-check in `Firewall.save()` would also cover wall-clock steps. But it leaves the rule for up to the
cap after a resume, adds wake-ups, and touches the code #999 rewrites. The `SuspendPost` hook is the small fix in the place
qubesd already handles a resume. The PR names the wall-clock gap in one line, so the maintainer can ask for the other design.
