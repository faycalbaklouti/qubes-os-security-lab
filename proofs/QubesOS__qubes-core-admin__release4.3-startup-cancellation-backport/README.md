# Startup cancellation from #867 on release4.3: backport test record

Backported to R4.3, ben's startup cancellation removes a preload dropped during its start in under a second, but it
hangs when the domain of a starting disposable is destroyed from outside. #1045 waits 5.5 to 18 s for the start instead.
This page records that backport of #867 and its tests on a bare-metal Qubes OS 4.3.2 machine. ben asked for the set in
his [review of #1045](https://github.com/QubesOS/qubes-core-admin/pull/1045#issuecomment-7837680261). The branch is
held for the hang and is not a pull request.

| | |
|---|---|
| Base | `release4.3` at `d092db8b` (version 4.3.55) |
| Branch | 7 commits, head `ecdd53a7`, tree `d10aaec1`; [patches](patches/) |
| From upstream, as `git cherry-pick -x` | "Clean return logic on transport success or failure" (0124bd1b, from #751); "Cancel startup on request for domain to stop" (9bb1f6d8), "Shield start cleanup from cancellation" (0be71ade), "Add tests for async_shield" (eac5a540), "Skip halted exception on kill if cancelled start" (4baafb2b), all from #867 |
| Ours, on top | "Adjust the startup cancellation backport for pylint" (the two lines main has); "tests: check that a cancelled call closes the connection" |
| Left out | the four logging commits of #867; #1005's follow-up stays as merged |
| Tested on | bare-metal Qubes OS 4.3.2, AMD CPU, Xen 4.19.6-9, dom0 kernel 6.18.66-2, template `fedora-44-xfce` |

The cherry-picks change the same lines as upstream. Two of them name a context change in one bracketed line: the 4.3
branch has no `notify_failed_startup()`, so the shield wraps the inline calls that send the start-failed event.

## The hang

When a disposable's domain is destroyed with `xl destroy` while `qvm-run --dispvm` starts it, the backport cancels
the start and never answers. Signed 4.3.55 fails at once and removes the disposable
([session log](live/session.log), backport arm K, signed arm B):

```text
backport:
[2026-12-18T11:25:56.708Z] S2 new domain 'disp3556' activated, destroying it with xl
2026-12-18T11:25:56.733882+00:00 dom0 qubesd[38927]: INFO: vm.disp3556: Cancelling domain startup
[2026-12-18T11:28:25.392Z] S2 qvm-run output: S2 qvm-run rc=124
[2026-12-18T11:28:25.606Z] disp3556: xl=0 qvm-ls=1 lvs=3 state=Halted
[2026-12-18T11:28:26.733Z] disp3556: xl=0 qvm-ls=1 lvs=0 state=Halted     (after a qubesd restart)

signed 4.3.55:
[2026-12-18T11:12:14.343Z] S2 new domain 'disp3461' activated, destroying it with xl
[2026-12-18T11:12:15.016Z] S2 qvm-run output: ...: Cannot connect to qrexec agent for 60 seconds, ...
[2026-12-18T11:12:15.233Z] disp3461: xl=0 qvm-ls=0 lvs=0 state=
```

`rc=124` is the 150 s limit of the test. The domain-stopped handler holds its lock while it waits for the cancelled
start. The start's failure path then removes the disposable and waits for that handler. Two test builds, which are not
for submission, show which part matters ([session log](live/session3.log), [diffs](patches/)):

| Build | Outside destroy during the start |
|---|---|
| signed 4.3.55 | fails at once, disposable removed |
| this backport | no answer in 150 s; still listed after a qubesd restart |
| without the wait that #1005's follow-up added to `_delete_domain()` | no answer in 150 s, twice; the disposable leaves the list but keeps its three snapshot volumes |
| without the `cancel_start()` call in the domain-stopped handler | fails at once and removes the disposable, twice, as 4.3.55 does |

Without the release4.3-only wait, I think the cleanup blocks in `remove_from_disk()` on the same lock: the disposable
left the list, which `_delete_domain()` does right before calling it. That is the code path main has, so main
probably hangs the same way. main was not run here.

## Cleanup during a start: the cost of each option

Time from qubesd's "Removing excess qube(s)" line to "Removing volume", for a preload dropped by setting
`preload-dispvm-max` to `''` ([times](live/drop-to-removal-times.txt), [script](scripts/drop_timing.py)). The machine
ran with KSM off, so it doesn't change these times:

| The preload was | signed 4.3.55 | this backport | #1045 |
|---|---|---|---|
| listed, not started | 0.3 s | 0.3 s | 0.3 s |
| starting or activating | 0.6 to 2.8 s | 0.6 to 0.7 s | 5.6 to 9.2 s |
| waiting for its halted net qube to start | 0.6 s, but it keeps running untracked with three volumes | 0.24 s | 17.4 to 17.7 s |

On the Intel machine used for the proof of #1045, #1045 took 5.5 to 7 s and 13.7 s in the same cases. Signed 4.3.55
removes the preload from its list quickly. In the net qube case its start goes on anyway: the domain runs while qubesd
no longer lists it, and its three snapshot volumes stay, both times. With the backport and with #1045, nothing is left.

## Other behaviour changes seen with the backport

- Killing or shutting down a qube during its start cancels the start, and `qvm-start` fails at once with "Got empty
  response from qubesd". Signed 4.3.55 and #1045 let the start complete.
- After a shutdown during a late start, the qube kept running while `qvm-start` reported that error.
- A cancelled early start leaves the qube halted with its three snapshot volumes. The next start works, and its
  shutdown cleans them up ([session 2 log](live/session2.log), S10).
- Dropping a preload whose start is starting its net qube also cancels the net qube's start: the net qube logs nothing
  after "Starting qube" ([session log](live/session.log), backport S8).
- A second client of a net qube whose first client was killed during the start came up normally, with qrexec to both
  (S5 and S9).

## Two smaller problems that main shares

Exception replies longer than about 214 KiB are cut off after 0124bd1b. The exception path closes the connection and
returns, and the new `finally:` then aborts it, which drops what was still queued. With default socket buffers
([check](scripts/exc_reply_check.py), [output](unit/exception-reply-check.txt)):

| Message | `release4.3` | this branch | main `fb2b66d8` |
|---|---|---|---|
| 32 KiB | complete | complete | complete |
| 256 KiB | complete | 219264 of 262163 bytes | 219264 of 262163 bytes |
| 1 MiB | complete | 219264 of 1048595 bytes | 219264 of 1048595 bytes |

`qubes.utils.async_shield()` returns before the shielded call finishes when its caller is cancelled. The next shielded
call then starts while the first still runs ([check](scripts/shield_order_check.py),
[output](unit/async_shield-order-check.txt)). The helper is identical on main ([diff](unit/async_shield-main-vs-branch.txt)).

## Unit tests and lint

Fedora 41 with Python 3.13, `qubes.tests.run` on the modules init, api, vm.dispvm, vm.qubesvm, vm.mix.dvmtemplate,
vm.adminvm, vm.init and api_admin ([per commit](unit/per-commit-summary.txt)). Every commit keeps the same 34
failures as `release4.3` in this container ([list](unit/release4.3-failing-tests.txt)), and none is new. The final tree
runs 791 tests.

| Tree | `test_011_call_cancelled_closes_connection` |
|---|---|
| `release4.3` plus the test only | FAIL, no EOF within 1 s ([log](unit/test_011-testonly.txt)) |
| the branch | ok ([log](unit/test_011-series.txt)) |
| the branch with 0124bd1b reverted | FAIL, no EOF within 1 s ([log](unit/test_011-noprereq.txt)) |

black (`-l80`) is clean at every commit. pylint fails at commits 2 to 5 on `too-many-lines` (3020 to 3033 lines of
3000), at commit 5 also on `inconsistent-return-statements`, and passes from our adjustment commit on
([per commit](lint/pylint-black-per-commit.txt)).
ben asked for his commits as is on #1005, so the fix sits in its own commit. mypy is clean.

## Test machine and runs

Three sessions ran under the machine's package-swap lock, with only dom0 running at the start. Each swapped
`qubes-core-dom0` and restarted qubesd, and each restored the signed 4.3.53 that was installed before, with `rpm -V`
output unchanged ([swap record](live/swap-log-lines.log)). The packages were built as shipped from the branch
([build script](rpm-build/build-core-dom0.sh), [digests](rpm-build/rpm-sha256.txt)). In the logs, B is signed 4.3.55,
K and K2 are this branch (K2 adds the test commit, and the two packages differ only in `qubes/tests/api.py`), and C2 is
#1045. KN and K3 are the two test builds. The throwaway qubes are a disposable template, an app qube, a net qube with
two clients, and a second net qube with its own disposable template for the preload case. The [scripts](scripts/) hold
every scenario.

## Not covered

The integration tests in `qubes/tests/integ/basic.py` and `dispvm.py` did not run: they need qubesd stopped, and the
machine is shared. main was not run. Preload use (S6d) failed on this machine with every package, because the
template's disposables fail `qubes.WaitForRunningSystem`. The 40000 MiB disposable of S6c starts on this machine, so
S6c is not a failed start here. S4 covers a late start failure.

Models used: backport, tests, test runs and this page by Claude Opus 5.5, review of the plan and of the final tree by GPT 6.3 Astra.

Written with AI assistance: AI models prepared the backport, ran the tests on a bare-metal Qubes OS 4.3.2 machine and wrote this page, with no check by hand.
