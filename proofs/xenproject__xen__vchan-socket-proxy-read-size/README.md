# The vchan socket proxy can abort on EAGAIN

The Xen vchan socket proxy can stop forwarding when a local socket read
returns `EAGAIN`. The tested fix leaves the input buffer count unchanged
when the socket has no data ready.

When the socket would block, `read()` returns `-1`. The proxy adds that
result to the signed buffer count, reducing it even though it read
nothing. The fix in `tools/vchan/vchan-socket-proxy.c` skips the update
and the verbose print on `EAGAIN`. The print path was checked in source
only.

The source history traces the bug to `14fe3ace50c3`, present in Xen
4.14.0. Stable branches 4.17 through 4.22 were checked in source only.

## Socket and transfer tests

The test exercised a real kernel `EAGAIN` on the local socket side of
the proxy. A real Xen vchan connected the control domain to a Linux PV
guest. The [full run log](e2e-vchan.log) records both builds and the
separate normal-use transfer.

| Run | Result |
| --- | --- |
| Stock proxy on `EAGAIN` | Aborted with `SIGABRT` |
| Patched proxy on `EAGAIN` | Survived and exited 0 |
| Patched proxy, normal use | 1 MiB each way; matching SHA-256 digests |

The patched `EAGAIN` run checked survival, not payload integrity.

<details>
<summary>Stock proxy abort output</summary>

```text
*** buffer overflow detected ***: terminated
```

</details>

## Environment and scope

The tests booted Xen `4.23-unstable` from staging at `fd1959f8f6f5`,
built with GCC 13.3.0. Xen ran inside x86-64 KVM with an Ubuntu 24.04 control
domain. KSM was on in the outer host and off in Xen dom0. These runs
checked correctness, not timing or memory use.

This is a functional bug under [Xen `AGENTS.md` §5.1][xen-scope].
The trigger was local to the control domain. The proxy aborted there,
and the test did not show a guest triggering it across a privilege
boundary.

The [original test record][original] has the serial log. The tests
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
