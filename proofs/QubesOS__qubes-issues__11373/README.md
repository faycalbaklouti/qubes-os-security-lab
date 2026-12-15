# qubes-issues#11373: the new tests for the clock timeout and the dom0 grant-page limit fail without the fixes and pass with them

The new tests check that dom0 gives up on a clock qube that never answers, and that dom0 raises its default limit for allocated grant pages. They fail on the code without the fix and pass with it. They ran in Fedora containers, with the stalled clock qube simulated by mocks, so this is not a Qubes OS run. The run of both pull requests on Qubes OS 4.3.2 on physical hardware is in [trace 66](../../traces/66-baremetal-open-prs-live-verify-2026-12-12.txt), sections 4 and 5 of its run report.

Issue: [QubesOS/qubes-issues#11373](https://github.com/QubesOS/qubes-issues/issues/11373). Two pull requests belong to it:

- [QubesOS/qubes-core-admin#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016) adds a lock and a timeout to `qubes.GetDate` and `qvm-sync-clock`.
- [QubesOS/qubes-core-admin-linux#253](https://github.com/QubesOS/qubes-core-admin-linux/pull/253) raises the default dom0 `xen_gntalloc` limit.

## Result

### qubes.GetDate and qvm-sync-clock

A standalone test file, `test_getdate_standalone.py`, runs both commands against a clock qube (`clockvm`) that never answers.

| Code | What happened |
|---|---|
| Without the fix | Both tests fail: `qubes.GetDate hung past timeout (elapsed=9.17s)` and `qvm-sync-clock hung indefinitely on stalled clockvm` |
| With the fix | Both tests pass, and `qubes.GetDate: Timed out waiting for clockvm` is printed six times |

The logs are [`02-core-admin-getdate-prefix-fail.log`](02-core-admin-getdate-prefix-fail.log) and [`02-core-admin-getdate-postfix-pass.log`](02-core-admin-getdate-postfix-pass.log).

### dom0 gntalloc limit

The first run covers the three new tests in `vmupdate/tests/test_dom0_gntalloc.py`.

| Code | What happened |
|---|---|
| Without the fix | All 3 fail, because the files they check don't exist yet |
| With the fix | The 3 pass, together with the 2 other tests of the folder |

The log with the fix also shows the formatter and the linter passing: `black`, and `pylint` at 10.00/10. The type checker `mypy` passes too.

A second pair of logs runs four tests against an earlier and a later version of the fix. In [`03v2-prefix.log`](03v2-prefix.log) the earlier version fails two of them. Its file `qubes-xen-gntalloc.conf` doesn't sort before an administrator file such as `gntalloc.conf`. Its `%post` snippet also raises the limit outside dom0. In [`03v2-postfix.log`](03v2-postfix.log) all four pass. At its head `6b501059`, the pull request names the file `00-qubes-xen-gntalloc.conf`. Its `%post` snippet checks that it runs in dom0.

## Environment

The tests ran in Fedora containers, and the stalled clock qube was simulated by mocks. The KSM state of the container host was not recorded. Without the fix, the GetDate test waited 9.17 s for the hung call. The tests don't measure small timing differences.

## Files

- [`02-core-admin-getdate-prefix-fail.log`](02-core-admin-getdate-prefix-fail.log), 1852 bytes: both clock commands without the fix.
- [`02-core-admin-getdate-postfix-pass.log`](02-core-admin-getdate-postfix-pass.log), 902 bytes: the same with the fix.
- [`03-core-admin-linux-prefix-fail.log`](03-core-admin-linux-prefix-fail.log), 34157 bytes: the gntalloc tests without the fix.
- [`03-core-admin-linux-postfix-pass-fc41.log`](03-core-admin-linux-postfix-pass-fc41.log), 1642 bytes: the same with the fix, in Fedora 41.
- [`03v2-prefix.log`](03v2-prefix.log), 3376 bytes, and [`03v2-postfix.log`](03v2-postfix.log), 717 bytes: the second pair.

The files are copied unchanged from the working directory of the test run.

Models used: tests by Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
