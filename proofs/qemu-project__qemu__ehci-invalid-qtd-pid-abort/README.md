# QEMU EHCI: a transfer descriptor with a SETUP or reserved PID on a non-zero endpoint aborts QEMU

A guest kernel can make QEMU abort by queueing one EHCI transfer descriptor (qTD) whose PID field says SETUP (code 2), or holds the reserved code 3, for an endpoint other than 0. `ehci_execute()` passes that PID straight to `usb_ep_get()`, which accepts only IN or OUT for such endpoints, and the assertion there ends the process:

```text
qemu-system-i386: ../hw/usb/core.c:770: struct USBEndpoint *usb_ep_get(USBDevice *, int, int): Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed.
```

In Qubes OS this QEMU runs inside the qube's own Linux stubdomain. Every HVM qube has the device (`usb-ehci` with a `usb-tablet`, added by libxl and never unplugged), so a qube that runs kernel code can stop its own emulated hardware this way, and nothing else. That is a self-inflicted denial of service, which neither the Qubes threat model nor QEMU's own security policy counts as a security issue. It is tracked as `bug:low` on the [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) and wasn't sent upstream: QEMU's contribution policy requires a human to file fuzzer findings and to write commit messages, and anonymous `Signed-off-by` lines aren't accepted ([policy excerpts](../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/verification/qemu-policy-excerpts.md)).

## Where

| | |
|---|---|
| Code | `hw/usb/hcd-ehci.c`, `ehci_execute()`: upstream QEMU code, not a Qubes patch; the call dates from `e59928b3d1` (2012) |
| Qubes OS 4.3.2 | `xen-hvm-stubdom-linux` 4.3.4: QEMU 9.0.2 with the `release4.3` patch queue at `45b6b8687b08` |
| Qubes `main` | `qubes-vmm-xen-stubdom-linux` 4.4.0 at `33cfacfd50a1`: QEMU 11.1.3 with the `main` patch queue |
| Upstream | QEMU master `20c0565dea` (v11.2.0-rc4, 11 December 2026), still the head after a fetch on 13 December |
| Reachable from | every HVM qube; the device presence was recorded live on a bare-metal Qubes OS 4.3.2 system ([device set](../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/devset/live-baremetal/)) |

## How it was found

On 13 December, `ehci-tablet` hit the assertion once on R4.3 with the tracker's fixes and once on `main`. Both saved inputs, the qtest trace the first one produced and its replay are in [`fuzzer-origin/`](fuzzer-origin/) (the binary inputs as hex dumps). The trace was reduced by hand to 23 commands. The first triage of the crash, with its own copy of the fix and its replays, is in [`triage/`](triage/).

## Reproducers

Three qtest scripts in [`poc/`](poc/). Each enables the EHCI PCI function, resets port 0 (the tablet), points the asynchronous list at one queue head for device 0 endpoint 1 with one qTD, and starts the controller. `ehci-setup-ep1.qtest` uses a token with PID code 2, `ehci-reserved-pid-ep1.qtest` PID code 3, and `ehci-control-in-ep1.qtest` a normal IN token as the control. [`poc/qtest-replay.py`](poc/qtest-replay.py) sends one command at a time and waits for QEMU's answer, as libqtest does; [`poc/run-qtest.sh`](poc/run-qtest.sh) is the wrapper that produced every file in [`poc/outputs/`](poc/outputs/), whose headers record the host, boot id, binary hash and QEMU version.

```text
python3 poc/qtest-replay.py --timeout 20 --gdb poc/ehci-setup-ep1.qtest \
  qemu-system-i386 -display none -machine accel=qtest -m 512M \
  -machine pc -nodefaults -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0 -L <pc-bios>
```

## Results

Exit status 1 is the sanitizer's abort report after the assertion; 0 means QEMU answered every command and exited normally. Per-run detail: [`poc/results-table.md`](poc/results-table.md).

| Build | IN token, endpoint 1 (control) | SETUP, endpoint 1 | reserved PID, endpoint 1 |
|---|---|---|---|
| Qubes OS 4.3.2 as shipped (9.0.2 + `release4.3` queue), stock | exit 0 | exit 1, assertion | exit 1, assertion |
| the same with the fix | exit 0 | exit 0, rejected | exit 0, rejected |
| 4.3.2 + the tracker's published fixes (`r43fix`), stock | exit 0 | exit 1, assertion | exit 1, assertion |
| the same with the fix | exit 0 | exit 0, rejected | exit 0, rejected |
| Qubes `main` (11.1.3 + `main` queue), stock | exit 0 | exit 1, assertion | exit 1, assertion |
| the same with the fix | exit 0 | exit 0, rejected | exit 0, rejected |
| upstream master `20c0565dea`, stock | exit 0 | exit 1, assertion | exit 1, assertion |
| the same with the fix | exit 0 | exit 0, rejected | exit 0, rejected |

The same cases ran again with QEMU's `usb_ehci_guest_bug` and `usb_ehci_packet_action` trace events on the R4.3 and master builds ([`poc/outputs-trace/`](poc/outputs-trace/)). With the fix, the SETUP case logs `alloc`, then `guest queued token with invalid pid`, then `free`. The IN control logs `alloc`, `process`, `free` on stock and fixed builds alike and never the new message. On the 9.0.2 builds the control also prints `processing error - resetting ehci HC` right after the packet is processed, identically on stock and fixed runs, so the fix doesn't cause it; 11.1.3 and master print that line only with `-d guest_errors`.

## Fix

[`patch/0001-hw-usb-hcd-ehci-reject-invalid-qTD-PID-before-usb_ep.patch`](patch/0001-hw-usb-hcd-ehci-reject-invalid-qTD-PID-before-usb_ep.patch) is a `git format-patch` on master `20c0565dea`; it also applies to 9.0.2 and 11.1.3 with line offsets. `ehci_execute()` checks the PID before use and returns -1 for a bad one, so `ehci_advance_state()` resets the controller as for other guest errors. This is the EHCI counterpart of two upstream fixes for the same assertion in the other host controllers: `3c3c233677` for OHCI and `d0af3cd027` for UHCI (CVE-2024-8354, QEMU issue 2548). The reserved PID is rejected on endpoint 0 too, where it used to end in a STALL; nothing valid uses that code. Drop the `Co-authored-by` trailer added by the export tool.

QEMU's own `tests/qtest/usb-hcd-ehci-test` (q35 with ICH9 EHCI and UHCI companions and a tablet) passes 6 of 6 on every stock and fixed build ([`regression/`](regression/)).

## Duplicate check

The tracker had no earlier finding for this assertion. Its patch `p3-qemu-902/0007` changes EHCI DMA error handling only. Upstream, `ehci_execute()` is unchanged on master, and no EHCI report was found in a web search on 13 December. The `usb_handle_packet()` direction check that landed upstream on 4 December 2026 (`1ec51a500b`) runs after `usb_ep_get()`, so it doesn't stop this assertion.

## Evidence tier and limits

Real QEMU binaries, built with ASan and UBSan from the shipped 9.0.2 tarball plus the Qubes `release4.3` patch queue, from 11.1.3 plus the `main` queue, and from upstream master, driven with qtest on an Ubuntu build host. Whether KSM was on there wasn't recorded, and no result here depends on timing or memory. The Qubes GUI display backend and Xen aren't part of these builds. Neither is on this code path. Nothing ran inside a live Qubes HVM. The audit alone wrote and tested the fix. No independent review.

## Files

| Path | What |
|---|---|
| `patch/` | the fix, as `git format-patch` on master |
| `poc/` | the three qtest scripts, the replay tool and wrapper, every output (`outputs/`, `outputs-trace/`) and the per-run results table |
| `regression/` | QEMU's `usb-hcd-ehci-test` on every stock and fixed build |
| `fuzzer-origin/` | the two campaign inputs (hex dumps), their replays and the qtest trace the reproducer was cut from |
| `triage/` | the first triage of the crash during the campaign: minimal reproducers, replays on the three builds, the fix as first applied in place, and the apply and build logs |

In the logs, `build-host-1` replaces the build host's name and `/srv/audit/qemu-fuzz` the internal work path. Nothing else was changed.

Models used: fuzzing and first triage by the campaign pass, whose model the lane files don't record apart from triage entries labelled Gemini 4 Carbon and Gemini 4 Neon, the fix as first applied in that pass and exported as the patch here, verification by Claude Opus 5.5 (the reproducers, the eight-build test matrix and the lane's report), text by Claude Fable 5.1.

Written with AI assistance.
