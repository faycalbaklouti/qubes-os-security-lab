# QubesOS/qubes-core-qrexec#257: the retry and its tests in separate commits

With this pull request, a qrexec call that asks for larger buffers falls back once to the default 64 KiB buffers when the larger ones can't be allocated. Its change is now two commits on `662cbf08`:

1. `qrexec-client-vm: retry with default buffers if allocation fails`: the retry in `agent/qrexec-agent-data.c`, the usage line and the manpage.
2. `tests: qrexec-client-vm buffers that cannot be allocated`: three tests in `qrexec/tests/socket/agent.py`.

The retry code is the same as in the commit that the end-to-end run of 12 December 2026 tested. Since then the usage line and the manpage were narrowed to say that only a size larger than the default falls back, which is what the code does. The full record of that run is the [record of 12 December](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c6cdab7c383cb9b679334d024d69326750fa1e35/proofs/QubesOS__qubes-core-qrexec__257/README.md). Its result is copied below.

## End-to-end result (12 December)

Bare-metal Qubes OS 4.3.2 with Fedora 44 qubes. The change was applied to `v4.3.15` and built as qube RPMs, which were installed in a clone of `fedora-44-xfce`. In each caller the gntalloc limit was 1024 pages, the kernel default without the GUI agent's raise. One call with 1 MiB buffers stayed open, then a second one started:

```
qrexec-client-vm --buffer-size=1048576 <target> test.L3Hold &
qrexec-client-vm --buffer-size=1048576 <target> test.L3Hold
```

| Second 1 MiB call | Official 4.3.15 | With the change |
|---|---|---|
| Exit code | 1, after 0 s | 0, after the 40 s of the service |
| Output | `gntshr: error: ioctl failed: No space left on device`, then `Data vchan connection failed` | the same gntshr error, then `Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes` and the service output |

With the limit back at 65536 pages, both callers made three default-size calls of 1 MB each and one call of 50 MB with 1 MiB buffers. All of them returned the right byte counts with exit code 0. The run didn't measure the target side.

## Checks of the two commits (16 December)

All checks ran in a Fedora 41 container with the CI's package list and `qubes-core-vchan-socket` at `e1da6dac`. Lint ran the way the shared `.lint` job runs it.

| Tree | Commit | Check | Result |
|---|---|---|---|
| base `662cbf08` | | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/base-suite.log)) |
| retry only | `e6f803e6` | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/fix-commit-suite.log)) |
| retry and tests, `babe5c6d` | `70eace14` | `xvfb-run ./run-tests` | 407 passed ([log](logs/unit/tests-commit-suite.log)) |
| retry and tests | `70eace14` | `USE_ASAN=1 xvfb-run ./run-tests` | 407 passed ([log](logs/unit/tests-commit-asan.log)) |
| base plus the tests commit | | the three new tests | the two fallback tests fail, the no-retry test passes ([log](logs/unit/base-plus-tests.log)) |
| both commits | | `black -l80 --check`, `pylint qrexec` | 43 files unchanged, 10.00/10 ([fix](logs/lint/fix-commit.log), [tests](logs/lint/tests-commit.log)) |

Reverting the retry from the final tree gives the same tree as the base plus the tests commit, so the run above is also the third arm.

The first suite run on the retry-only commit failed `test_service_close_stdout_stderr_early` with a `BrokenPipeError` ([log](logs/unit/fix-commit-suite-first-run.log)). That test failed 1 of 20 runs on the untouched base and 0 of 20 on the retry-only commit ([base](logs/unit/flaky-test-base.log), [retry](logs/unit/flaky-test-fix-commit.log)). The suite passed on the next run.

## Not covered

- The target side of the failed call.
- A system with packages built from `main` (4.4).
- The narrowed usage line and manpage were not part of the 12 December packages.

## Files

| Path | Content |
|---|---|
| `logs/unit/` | the suite on the base and on each commit, ASan/UBSan, the new tests on the base, the flaky test |
| `logs/lint/` | black and pylint on each commit |
| `kit/` | the container definitions and the scripts that ran these checks |

The logs don't name the build host, and the working directories of the scripts are shortened.

Written with AI assistance: the commit split, the checks and this page are AI work, and none of it was checked by hand.
