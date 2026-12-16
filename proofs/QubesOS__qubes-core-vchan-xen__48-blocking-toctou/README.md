# QubesOS/qubes-core-vchan-xen#48: a qube that rewrites its ring indices can still leave a dom0 vchan call stuck after it dies, 14 December 2026

A qube that changes its vchan ring indices at the right moment can leave a dom0 vchan call blocked after the qube is destroyed. The dead domain then stays in `xl list` as `(null)` until the dom0 process is killed by hand. The death watch that [QubesOS/qubes-core-vchan-xen#48][pr48] added on 13 December, fixing [QubesOS/qubes-issues#9884][i9884], doesn't reach this case.

With #48, a blocking call in dom0 waits on the event channel and on a `@releaseDomain` xenstore watch together. It calls libxenvchan only when the call can complete at once. To decide that, the wrapper reads the ring indices, and libxenvchan then reads the same indices again from the shared page. The qube owns half of those indices. If it changes them between the two reads, libxenvchan sees nothing to do and waits on the event channel alone, where the watch can't reach it.

The runs show it on the stock qrexec-daemon of Qubes OS 4.3.2 and on three of the four blocking calls, with libvchan built from `main` at `866285a`. A test build that waits only in the wrapper removes it. `main` was still at `866285a` on 16 December. Nothing was posted upstream. The bug has no security impact, and non-security findings made by reading code stay in this tracker unless a user reports the problem ([judged `bug:low`](#models)).

## Why this is not a security issue

The vchan peer is a compromised qube. It controls its side of the shared ring page and can send event-channel notifications at will. It can affect only its own dom0 helper during a blocking call. That helper doesn't exit when the qube is destroyed, and the dead domain shows as `(null)` until `kill -9`. Nothing here reads another qube's data or writes anything in dom0, and the qube could already leave such a process behind before #48 by other means. The Qubes threat model doesn't count this kind of denial of service as a security issue.

## Setup

| Item | Value |
|---|---|
| System | Qubes OS 4.3.2 in a nested VM, dom0 Fedora 41, Linux `6.18.64-1.qubes.fc41.x86_64`, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`) |
| Stock packages | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41` |
| Package under test | `qubes-libvchan-xen` built from `main` `866285adb878` as `4.2.8.866285a-1.fc41`, and the same with `fix.patch` as `4.2.8.866285a.fix-1.fc41`; the SHA-256 of the installed `libvchan-xen.so.1` is at the top of each arm |
| Test qubes | `work` (the peer under test) and `peer` (a second qube, only shut down to check the watch) |
| KSM | on in the host that ran the nested VM; the checks use bounds of seconds, no timing figure is claimed |
| Date | 14 December 2026, 09:55 to 12:00 UTC, two boots (`boot_id` in each log) |

The logs and scripts were edited only to give the qubes role names and to call the scratch directory `/root/repro`. In two logs, script output also names `work` as `v1` and `peer` as `v2`.

## Three arms against the real qrexec-daemon

The guest side was a small program that replaces the qrexec agent on port 512, sends valid connection headers and moves its producer index back and forth while the daemon is in its blocking receive. The daemon is the stock `qubes-core-qrexec-dom0-4.3.15-1` binary. All three arms are in [`qrexec-daemon-3arms.log`](qrexec-daemon-3arms.log).

| Arm | Package | Before `qvm-kill work` | 10 s after `qvm-kill work` |
|---|---|---|---|
| 1, before | `4.2.8.866285a-1` | the daemon (pid 4072) is parked in `evtchn_read` within 0.6 s | still parked; `(null)` domain 1 in `xl list` until `kill -9` |
| 2, with `fix.patch` | `4.2.8.866285a.fix-1` | the daemon (pid 4806) never enters `evtchn_read`; it waits in `poll` | exited with "Error while vchan recv params, exiting"; no `(null)` domain |
| 3, back to the first package | `4.2.8.866285a-1` | parked in `evtchn_read` within 3.1 s (pid 6030) | still parked; `(null)` domain 3 until `kill -9` |

From arms 1 and 2:

```text
AFTER_10S_BASELINE: REAL_QREXEC_DAEMON=STUCK pid=4072 wchan=evtchn_read
(null)                                       1     0     2     --p--d      46.4
AFTER_10S_PATCHED: REAL_QREXEC_DAEMON=EXITED
2026-12-14 11:58:26.993 qrexec-daemon[4806]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params, exiting
```

## Three arms against the four blocking calls

A dom0 test program made each of the four blocking calls on its own vchan, against a guest program that flips the matching index. The calls are `libvchan_send`, `libvchan_write`, `libvchan_recv` and `libvchan_read`.

| Arm | Package | Result | Log |
|---|---|---|---|
| control, before | `4.2.8.866285a-1` | an honest peer that just stops reading: the blocked `send` returned -1 2.4 s after `qvm-kill`, no `(null)` domain. This is the case #48 fixed | [`arm1-direct-baseline.log`](arm1-direct-baseline.log) |
| 1, before | `4.2.8.866285a-1` | all four calls entered `evtchn_read` at some point; after `qvm-kill`, `send` and `read` were still there 10 s later and domain 12 stayed as `(null)` until `kill -9`, while `write` and `recv` had returned -1 | same log |
| 2, with `fix.patch` | `4.2.8.866285a.fix-1` | none of the four entered `evtchn_read`; all four, the control case and the daemon had exited 5 s after `qvm-kill`; no `(null)` domain | [`arm2-direct-patched.log`](arm2-direct-patched.log) |
| 3, back to the first package | `4.2.8.866285a-1` | `send` and `recv` entered `evtchn_read`; `recv` was still there 10 s after `qvm-kill` and domain 18 stayed as `(null)` until `kill -9` | [`arm3-direct-revert.log`](arm3-direct-revert.log) |

Whether a run sticks depends on where the index flip lands, so the four calls don't all stick in every arm. Each arm on the unpatched package left at least one process and one `(null)` domain behind. The patched arm left none.

## Other checks

While reviewing #48, marmarek reported two problems he couldn't reproduce later: every qrexec-daemon spinning in `ppoll()` after one qube shut down, and a daemon that exited early. Both were tried on Xen 4.19, where the plain `@releaseDomain` watch fires for every domain. Shutting down the second qube left the daemon of `work` with no CPU time used (`cpu_ticks_delta=0`). That daemon also kept serving commands after a pause and unpause ([`arm1-direct-baseline.log`](arm1-direct-baseline.log)). With #48 the daemon had two threads, including libxenstore's watch reader. Besides its event channel and grant descriptors, it held an epoll descriptor, a pipe pair and a second xenstore socket ([`qrexec-daemon-3arms.log`](qrexec-daemon-3arms.log)).

Regression checks on the patched package ([`arm2-direct-patched.log`](arm2-direct-patched.log)):

- `qvm-run` and the `qubes.WaitForSession` service
- a 50 MiB transfer into the qube and back, with the same SHA-256 at both ends
- `qvm-pause` and `qvm-unpause` during a running `qvm-run`
- `qvm-shutdown --wait`

The `qrexec-client -w 5` check against a qube whose agent is stopped first ran after the daemon had already exited, so it only hit a missing socket. Repeated before the revert with the agent paused, it timed out after 5 s with "vchan connection timeout" and exit code 125 ([`arm3-direct-revert.log`](arm3-direct-revert.log), first lines).

Compile checks of the patched tree with the repository's `-Wall -Wextra -Werror`: clean with the default Xen 4.21 headers and with `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH` (the Xen 4.22 watch path). The sanitizer build compiled but did not link because the container had no `libasan` ([`compile-matrix.log`](compile-matrix.log)).

## How to repeat it

Build `qubes-libvchan-xen` from `main` as a package, with and without `fix.patch`. Put both packages and the compiled test programs under `/root/repro` in a throwaway Qubes OS 4.3.2 dom0. The scripts in `scripts/` run the arms from dom0 and copy the guest program into the qube. `03a`, `03b` and `03c` are the direct-call arms, and `03e` runs the qrexec-daemon arms. The user-visible check in every arm is `xl list` ten seconds after `qvm-kill work`.

## What was not tested

- Xen 4.22 and its `@releaseDomain/<domid>` watch: compile-checked only.
- The other dom0 vchan users: qubesdb-daemon, qubes-guid and pacat-simple-vchan. The verification pass found nothing in their use of the select descriptor and `fork()` but ran no guest program against them.
- A sanitizer run, because the build failed to link, and a stubdom build, which the logs don't show.
- Timing. KSM was on in the host, and the 0.6 s and 3.1 s above are the moments the probe saw the daemon parked, not a measurement of the window.

## Files

- [`fix.patch`](fix.patch): the change the patched arm ran. It calls libxenvchan with `blocking` cleared so the call returns 0 instead of waiting, and loops in the wait of the wrapper. The verification pass used it only for testing and never submitted it.
- [`repro/`](repro/): the test programs.
  - `vchan_dom0_test.c` is the dom0 side, one blocking call per run.
  - `vchan_guest_flipper.c` is the guest side.
  - `qrexec_recv_probe.c` is the guest side for the qrexec-daemon arms.
- [`qrexec-daemon-3arms.log`](qrexec-daemon-3arms.log), [`arm1-direct-baseline.log`](arm1-direct-baseline.log), [`arm2-direct-patched.log`](arm2-direct-patched.log), [`arm3-direct-revert.log`](arm3-direct-revert.log), [`compile-matrix.log`](compile-matrix.log): the runs, with the package versions, library hashes and `boot_id` at the top of each.
- [`scripts/`](scripts/): the four arm scripts as they ran, with the qube names mapped to roles.

[pr48]: https://github.com/QubesOS/qubes-core-vchan-xen/pull/48
[i9884]: https://github.com/QubesOS/qubes-issues/issues/9884

<a id="models"></a>
<!-- models: QubesOS/qubes-core-vchan-xen#48-blocking-toctou -->
<details><summary>Models by step, including refusal fallbacks, from transcripts and review records</summary>

| Step | Model |
|---|---|
| finding | the first-pass review of the upstream changes of 12 to 14 December; its model is not recorded in its files |
| verification | Gemini 4 Neon: the live arms, the compile checks, the source read of the other vchan users and the duplicate check; its first setup attempt had a few fallback turns on Gemini 4 Carbon and Claude Opus 5.5 before any run |
| code | Gemini 4 Neon: `fix.patch` and the three test programs, test material only, never submitted |
| review | prose critique: see the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md) |
| text | Claude Fable 5.1 wrote it from the logs above; Claude Opus 5.5, as the refusal fallback, made the later edits |
| kind judgement | `bug:low`, proposed by the verification pass and kept when the comment for #48 was held back on 14 December: availability only, the misbehaving qube's own helper, not a regression against the code before #48 |

</details>
<!-- /models: QubesOS/qubes-core-vchan-xen#48-blocking-toctou -->

Written with AI assistance: AI models found the gap by reading the merged commit, confirmed it in the runs above and wrote this page, and nothing was checked by hand.
