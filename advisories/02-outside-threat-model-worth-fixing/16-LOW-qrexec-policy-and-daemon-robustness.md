# qrexec: an interrupted policy save can block all inter-qube calls, plus smaller robustness bugs

An interrupted save of a qrexec policy file can leave a temporary file behind. dom0 then denies every call that a qube starts. The calls work again once someone removes that file in dom0.

These bugs are not security vulnerabilities under the Qubes threat model, because no untrusted qube can trigger the main one. It needs someone who is already allowed to replace policy, which Qubes OS treats as equal to dom0. The others affect only the calling qube, are dom0 command-line bugs, or are not in Qubes OS 4.3.2. They are still worth fixing because one failed save should not stop all calls between qubes.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW |
| Threat model | Outside. No untrusted qube can trigger the main item. |
| Shown by | Python and C regression tests, failing before the fix and passing after. Live on Qubes OS 4.3.2: the `--path` crash and, on bare metal, a caller left waiting after its policy helper died and a wrong name in a log message. The read past the table was reached only in tests. |
| Upstream | Two items are open as issues with one pull request. The rest was not sent. See [Upstream](#upstream). |
| Fix | One patch in this repository. Review points are still open. |

## Plain-English summary

qrexec is how qubes talk to each other and to dom0, under rules kept in policy files. The tool that saves a policy file writes a temporary file into the live policy folder first. If that save is interrupted, for example by a full disk, the temporary file stays behind. Its name is not a valid policy file name, so the loader refuses the whole folder and every qube-initiated call is denied until someone removes the file in dom0.

It fails safe: calls are denied, not allowed. It is a reliability problem.

## What goes wrong

### An interrupted policy save leaves a file that blocks all policy loading

The review found it real. But it fails closed, and it needs an authorized policy change plus a crash. An attacker cannot trigger it. Rating: LOW.

### A qube can name itself as the target using its UUID

That gets the call past the "no calls to yourself" check. The qube only reaches itself, where it already runs. Rating: LOW.

### A dom0 helper crashes on a service name longer than 255 bytes

This is not in Qubes OS 4.3.2. The defect exists only on the 4.4 line (upstream `main`), and the installed version 4.3.15 does not have it. On 4.4 it needs a dom0 policy that allows arbitrary service names to dom0, which no default policy does. It has no impact on Qubes OS 4.3.2.

### A policy helper killed by a signal leaves its slot occupied

After 256 of those, the calls of that qube are refused. It affects only the daemon of the calling qube. Rating: LOW.

On bare-metal Qubes OS 4.3.2, the caller of a killed handler was still waiting after 60 seconds with the stock daemon. With pull request #256 it got `Request refused` after 4 seconds ([proof][proof256]).

### `qrexec-policy-exec --path` crashes

The command crashes with an error instead of evaluating. It is a dom0 command-line bug, not a security issue. It was seen live on `qubes-core-qrexec-dom0-4.3.15-1.fc41`: [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 207-210.

### Smaller C defects

There are three: an off-by-one read in an error message, a wrong `free` in a function nothing calls, and closing an unset descriptor. The off-by-one read is the one reported as [qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) (see [Upstream](#upstream)). A guest cannot reach them, or they are dead code. Rating: LOW.

## Who is affected

The audit found the bugs in `qubes-core-qrexec` at commit `662cbf0`, version 4.4.2. The dom0 of the updated test system had `qubes-core-qrexec-dom0-4.3.15-1.fc41` installed.

## Fix and how it was tested

[`patches/qubes-core-qrexec.patch`](../../patches/qubes-core-qrexec.patch) is commit `4e82dcd` and touches 18 files. The temporary file now gets a name the loader ignores and is removed on failure.

[`patches/qrexec-evidence.md`](../../patches/qrexec-evidence.md) records the testing of the first version, commit `f54d351`. The new C harness goes from 1 of 7 and 1 of 3 passing to 7 of 7 and 3 of 3. The 7 new policy tests go from failing to passing. The full suite has the same 5 failures before and after the change.

The first review ran the policy tests again and they passed. The published patch is a later revision.

### Upstream

Two items went upstream as issues, and one open pull request fixes both: [qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256). The policy helper killed by a signal is [qubes-issues#11399](https://github.com/QubesOS/qubes-issues/issues/11399). The read past the table of pending calls in a log message is [qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331). Both issues are open.

The pull request was tested live on bare metal on 12 December 2026. For an unknown connection the stock daemon logged the name of an unrelated pending call, and the patched daemon the name it received. The read past the end of the table needs all 256 slots in use, which this setup could not reach on a default dom0, so only the tests of the pull request cover it ([proof][proof256]).

The interrupted policy save, the UUID self-target, the `--path` crash and the dead-code C fixes were not sent. They need an authorized policy writer plus a crash, reach only the caller itself, or concern the dom0 command line only. A related path was sent: a bad rule written through `policy.RegisterArgument` is [qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378) and [qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), both open.

The fix for service names over 255 bytes was not sent either. The defect is not in 4.3.2 and cannot be reached with default policies on 4.4.

The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

### Open review points

The temporary file name is the same for every save of a given policy file. Two saves of the same file at the same time can delete each other's temporary files. The second review recommends a unique name per writer.

The patch also rewrites how an "ask" rule works out its target. The first review said this needs upstream review. The second review found that UUID-style targets reach the confirmation dialog in a form it cannot display. It also found that a call to the qube itself is still offered in the dialog before being refused.

## Technical details

The temporary policy file is written at `qrexec/policy/admin.py:242-251`.

The UUID self-target is at `qrexec/policy/parser.py:787-789`.

The long service name is handled at `daemon/qrexec-daemon-common.c:577-579`.

The slot leak is at `daemon/qrexec-daemon.c:821-823`.

The `--path` crash is at `qrexec/tools/qrexec_policy_exec.py:247`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a qube could take over the instruction pointer (`RIP`) of `qrexec-daemon`. No tested case did, before or after the fix (`PC_CONTROLLED = 0`), and the daemon binary contains no dynamic indirect call instruction at all. The same check covers the `/dev/xen/*` device nodes, which only local `root` and `qubes` processes inside the same domain can reach. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

`elf_cfg_check.py` found `0` dynamic indirect calls across all `4,919` `.text` instructions of `qrexec-daemon`, with `0` non-CRT dynamic indirect jumps. Only the 2 glibc CRT startup stubs `register_tm_clones`/`deregister_tm_clones` use `jmp *%rax`.

`struct _policy_pending` has `0` pointers, and `i == 256` only reads the adjacent `.bss` `clients[0].version` into `qrexec_log`.

The same result holds across `xen-gntalloc.ko` (`24` fns), `xen-gntdev.ko` (`98` fns), `xen-privcmd.ko` (`58` fns), `xen-scsiback.ko` (`92` fns, unloaded by default), and `xen_pcibk_disconnect`.

The mechanism suites `M3`/`M7` ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md)) and `M9` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)) also found PIE + Full RELRO + NX and an async-signal-safe `sigchld_handler`, and `0` `LD_PRELOAD`/`BASH_ENV` environment fields in `qrexec.h`.

After the fixes (`11331a..g`, `11327b`, `m2-04`, `libxl-qmp-01`), `12/12` subtests exit `0` with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 for `qrexec-daemon`: `0` dynamic indirect calls across the entire 4,919-instruction `.text` binary. The `/dev/xen/*` nodes are Class B: `0660 root:qubes`, local only, plus `0` indirect calls across 4 `.ko` modules. The result is `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-08-11331-dom0-xen-devs-qrexec.md`](../../verification/pc-control-proofs/proofs/lane-08-11331-dom0-xen-devs-qrexec.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-08-11331-dom0-xen-devs-qrexec.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py
```

</details>

## Corrections to this page

An earlier MEDIUM label and an "in threat model" placement were rejected by two reviews.

An earlier claim about Qubes OS R4.2 was never checked and has been removed.

On 12 December 2026 the upstream status per patch was added.

On 15 December 2026 the live test of pull request #256 was added. The page had said that only the `--path` crash was seen on a live system.

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md). Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 09". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes: [`audit/phase1/qrexec.md`](../../audit/phase1/qrexec.md).

</details>

[proof256]: ../../proofs/QubesOS__qubes-core-qrexec__256/README.md

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
