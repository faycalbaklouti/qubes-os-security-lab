# Concurrent HypFS reads can return the wrong value

Tools in Xen's control domain can get the wrong value or an error when
they read different HypFS paths at the same time. Giving each call its
own path buffer eliminated the errors in the recorded tests.

In `xen/common/hypfs.c`, `do_hypfs_op()` uses one static path buffer
under a shared read lock. The read lock allows concurrent callers, so
one call can overwrite the path before another finishes looking it up.

The source history traces the bug to `5b5ccafb0c42`, present in Xen
4.14.0. Stable branches 4.17 through 4.22 were checked in source only.

## Concurrent read test

Two threads read different paths 200,000 times each. The test counted
both wrong values and failed reads as errors.

| Build and full log | Errors in 400,000 reads |
| --- | ---: |
| [Stock release](stock-debugn-e2e.log) | 12,215 |
| [Patched release](patched-debugn-e2e.log) | 0 |
| [Patched debug](patched-debugy-e2e.log) | 0 |

The record has no stock debug run. Only the patched builds ran the
ordinary-use checks: `xenhypfs` listing, reading and writing, plus the
Xen Test Framework selftests. Both selftest runs passed. The release
log shows a changed setting after the write. The debug log shows the
same value before and after.

<details>
<summary>Error totals from the three builds</summary>

Stock release:

```text
TOTAL_ERRORS=12215
```

Patched release and patched debug each logged:

```text
TOTAL_ERRORS=0
```

</details>

## Environment and scope

The tests booted Xen `4.23-unstable` from staging at `fd1959f8f6f5`,
built with GCC 13.3.0. Xen ran inside x86-64 KVM with an Ubuntu 24.04 control
domain. KSM was on in the outer host and off in Xen dom0. These runs
checked correctness, not timing or memory use.

This is a functional bug under [Xen `AGENTS.md` §5.1][xen-scope].
HypFS reads require `XSM_PRIV`. The test used that privilege in the
control domain and did not cross a privilege boundary.

Two early runs used a harness that deliberately supplied a bad path
length in half its calls. Those runs are not part of these results.
The [original test record][original] has the serial logs. The tests
did not cover bare metal or Qubes OS packages.

[xen-scope]: https://github.com/xen-project/xen/blob/28bd01fa26a37e9ecf51449b078dc04dcbc37eac/AGENTS.md#51-is-it-a-security-issue-decide-in-this-order
[original]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xen__staging-rfc-e2e%2D2026-12-12/README.md

<details>
<summary>Models used</summary>

| Step | Model |
| --- | --- |
| Original finding and fix | Not recorded |
| Patch kit preparation | Gemini 4 Carbon, Claude Opus 5.5 |
| Patch kit review | Gemini 4 Carbon |
| Live tests | Claude Opus 5.5 |
| Standalone proof rewrite and evidence checks | GPT 6.2 Sol |
| Council review of the proof page | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it.
