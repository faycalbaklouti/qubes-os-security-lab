# QubesOS/qubes-core-admin#1005: end-to-end test (and a fix found by it)

PR: https://github.com/QubesOS/qubes-core-admin/pull/1005 ("dispvm: delete halted auto_cleanup qubes on failed
start"), base `release4.3`. Tested heads: `d247461289972cf23bca90ef45eabba0ba09e836` (original) and
`5e6c1d25d1143e5cedf4159cce5392c4e7f24d0d` (current, pushed 2026-12-12 12:22 UTC after this test).

Evidence tier: live, bare metal, packages built as RPMs from the PR branch (release4.3 = 4.3.53 + pylint
adjustments), stock = the signed `qubes-core-dom0-4.3.53-1.fc41`. KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

`e2e-l1-dvmf` is a disposable template with `memory`/`maxmem` 40000 MiB on a 32 GiB host, so every start fails with
"Not enough memory". `e2e-l1-dvm` is a normal disposable template.

| case | stock 4.3.53 | original head `d2474612` | current head `5e6c1d25` |
|---|---|---|---|
| `qvm-run --dispvm=e2e-l1-dvmf -- true` (start fails) | fails; halted `dispNNN` left behind | fails; disposable removed | fails; disposable removed |
| named disposable of `e2e-l1-dvmf`, `qvm-start` (fails) | kept (Halted) | kept (Halted) | kept (Halted) |
| regression: `qvm-run -p --dispvm=e2e-l1-dvm -- 'echo ...'` | runs, disposable removed | command runs, then `qvm-run` **hangs** in cleanup; disposable never removed (killed by hand after 6 min) | runs, disposable removed |
| regression: named disposable of `e2e-l1-dvm` starts, stops, stays | yes | yes | yes |

The hang on the original head: after the command, `qvm-run` asks qubesd to kill the disposable. The kill fires
`domain-shutdown`, and its handler `DispVM.on_domain_shutdown()` -> `_delete_domain()` waited for
`_domain_stopped_future`. Event handlers run in their own task (`fire_event_async` uses `asyncio.create_task`), so
the `current_task() is not _domain_stopped_future` guard never matched and the handler waited for the very future
that was waiting for it. The current head skips that wait in the `domain-shutdown` handler
(`_delete_domain(wait_for_stop=False)`); other callers still wait. `test_028` now fires `domain-shutdown` through
`fire_event_async` inside a pending `_domain_stopped_future` with a 10 s timeout: it fails with `TimeoutError` on
the original code and passes with the fix (`qubes.tests.vm.dispvm`: 22 tests, OK on the fix; the original code with
the new test: 1 error).

Note on `run-1005fix.log`: its stock arm was disturbed by another test lane on the shared machine (a policy file
with an invalid name made qubesd's `admin.vm.Kill` fail with `AccessDenied: invalid filename:
/etc/qubes/policy.d/29-e2e-I.policy` for about 15 s), so the stock column above comes from the clean stock arm in
`run-1005-origHEAD-d2474612.log`. The current-head arm ran after that file was gone.

Restore: signed `qubes-core-dom0-4.3.53-1.fc41` reinstalled after each run, `rpm -V` clean apart from the
pre-existing `/var/run/qubes` note; all test disposables removed.

## Not covered

Preloaded disposables with a failing start were not exercised. pylint was not run locally on the fix (black: clean).

Files: `raw/run-1005-origHEAD-d2474612.log`, `raw/run-1005fix.log`, `raw/unit-*.log`, `traces.md`.
