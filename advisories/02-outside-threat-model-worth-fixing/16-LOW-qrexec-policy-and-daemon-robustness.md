# qrexec: an interrupted policy save can block all inter-qube calls, plus smaller robustness bugs

| | |
|---|---|
| **Severity** | LOW. An earlier MEDIUM label and "in threat model" placement were rejected by two reviews. |
| **Why this is not a security bulletin** | No untrusted qube can trigger the main item: it needs someone who is already allowed to replace policy, which Qubes treats as equal to dom0. The other items affect only the calling qube's own connection. |
| **How it was proven** | Python and C regression tests, failing before the fix and passing after. One item was also seen on the live Qubes 4.3.2 lab. |
| **Hostile review** | Covered by the first and second reviews ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md), [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md)). |
| **Fix** | [`patches/qubes-core-qrexec.patch`](../../patches/qubes-core-qrexec.patch). Review points are still open. |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Plain-English summary

qrexec is how qubes talk to each other and to dom0, under rules kept in policy files. The tool that saves a policy file writes a temporary file into the live policy folder first. If that save is interrupted, for example by a full disk, the temporary file stays behind. Its name is not a valid policy file name, so the loader refuses the whole folder and every qube-initiated call is denied until someone removes the file in dom0.

It fails safe: calls are denied, not allowed. It is a reliability problem.

## What goes wrong

| What | Result of review |
|---|---|
| **An interrupted policy save leaves a file that blocks all policy loading.** | Real, but it fails closed and needs an authorised policy change plus a crash. Not attacker-triggerable. LOW. |
| **A qube can name itself as the target using its UUID** and get past the "no calls to yourself" check. | The qube only reaches itself, where it already runs. LOW. |
| **A dom0 helper crashes on a service name longer than 255 bytes.** | Not in Qubes 4.3.2: the defect exists only on the 4.4 line (upstream `main`), and the installed version 4.3.15 does not have it. On 4.4 it needs a dom0 policy that allows arbitrary service names to dom0, which no default policy does. No impact on Qubes 4.3.2. |
| **A policy helper killed by a signal leaves its slot occupied.** After 256 of those, that qube's calls are refused. | Affects only the calling qube's own daemon. LOW. |
| **`qrexec-policy-exec --path` crashes** with an error instead of evaluating. | A dom0 command-line bug, not a security issue. Seen live on `qubes-core-qrexec-dom0-4.3.15-1.fc41`: [`traces/01`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt), lines 207-210. |
| **Smaller C defects:** an off-by-one read in an error message, a wrong `free` in a function nothing calls, closing an unset descriptor. | Not reachable by a guest, or dead code. LOW. |

## Who is affected

Found in `qubes-core-qrexec` at `662cbf0` (version 4.4.2). The updated lab dom0 has `qubes-core-qrexec-dom0-4.3.15-1.fc41` installed. An earlier claim about Qubes R4.2 was never checked and has been removed.

## Fix and how it was tested

[`patches/qubes-core-qrexec.patch`](../../patches/qubes-core-qrexec.patch) (commit `4e82dcd`, 18 files). The temporary file now gets a name the loader ignores and is removed on failure.

[`patches/qrexec-evidence.md`](../../patches/qrexec-evidence.md) records the first version (commit `f54d351`): the new C harness goes from 1 of 7 and 1 of 3 passing to 7 of 7 and 3 of 3, and the 7 new policy tests go from failing to passing. The full suite has the same 5 failures before and after the change. The first review ran the policy tests again and they passed. The published patch is a later revision.

Open points from the reviews:

- The temporary file name is the same for every save of a given policy file. Two saves of the same file at the same time can remove each other's temporary file. The second review recommends a unique name per writer.
- The patch also rewrites how an "ask" rule works out its target. The first review said this needs upstream review. The second found that UUID-style targets reach the confirmation dialog in a form it cannot display, and that a call to the qube itself is still offered in the dialog before being refused.

## Technical details

| Item | Location |
|---|---|
| Temporary policy file | `qrexec/policy/admin.py:242-251` |
| UUID self-target | `qrexec/policy/parser.py:787-789` |
| Long service name | `daemon/qrexec-daemon-common.c:577-579` |
| Slot leak | `daemon/qrexec-daemon.c:821-823` |
| `--path` crash | `qrexec/tools/qrexec_policy_exec.py:247` |

Original first-pass audit notes: [`audit/phase1/qrexec.md`](../../audit/phase1/qrexec.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 for `qrexec-daemon` (`0` dynamic indirect calls across the entire 4,919-instruction `.text` binary) & Class B for `/dev/xen/*` (`0660 root:qubes` local-only + `0` indirect calls across 4 `.ko` modules); `PC_CONTROLLED = 0` pre & post
- **What the proof shows:** In plain English: `qrexec-daemon` contains zero dynamic indirect call instructions in its entire binary, and `/dev/xen/*` device nodes are reachable only by local `root`/`qubes` processes inside the same domain. `elf_cfg_check.py` proves **`0` dynamic indirect calls** across all `4,919` `.text` instructions of `qrexec-daemon` (with `0` non-CRT dynamic indirect jumps; only the 2 glibc CRT `register_tm_clones`/`deregister_tm_clones` startup stubs use `jmp *%rax`) (`struct _policy_pending` has `0` pointers, and `i == 256` only reads adjacent `.bss` `clients[0].version` into `qrexec_log`) as well as across `xen-gntalloc.ko` (`24` fns), `xen-gntdev.ko` (`98` fns), `xen-privcmd.ko` (`58` fns), `xen-scsiback.ko` (`92` fns, unloaded by default), and `xen_pcibk_disconnect`. Obscure-mechanism suites ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`) also confirm PIE + Full RELRO + NX, async-signal-safe `sigchld_handler`, and `0` `LD_PRELOAD`/`BASH_ENV` environment fields in `qrexec.h`. Post-fix (`11331a..g`, `11327b`, `m2-04`, `libxl-qmp-01`), `12/12` subtests exit `0` with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-08-11331-dom0-xen-devs-qrexec.md`](../../verification/pc-control-proofs/proofs/lane-08-11331-dom0-xen-devs-qrexec.md) (JSON verdict: [`lane-08-11331-dom0-xen-devs-qrexec.json`](../../verification/pc-control-proofs/verdicts/lane-08-11331-dom0-xen-devs-qrexec.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py
  ```

