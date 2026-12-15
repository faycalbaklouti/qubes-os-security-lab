# finding-01: an HVM can abort its own stubdomain QEMU through the emulated EHCI controller

Status: confirmed on real QEMU builds; fix written and tested; kept in the tracker. Not a security
issue, because the only thing an attacker can stop this way is its own qube.

## What breaks

Code with kernel privileges in an HVM qube can make that qube's device model abort. It queues an
EHCI transfer descriptor (qTD) whose PID field says SETUP (code 2), or holds the reserved code 3,
for an endpoint other than 0. `ehci_execute()` passes that PID straight to `usb_ep_get()`, which
only accepts IN or OUT for such endpoints. Upstream master, stock build:

```
qemu-system-i386: ../hw/usb/core.c:770: struct USBEndpoint *usb_ep_get(USBDevice *, int, int): Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed.
```

In Qubes this QEMU runs inside the qube's own Linux stubdomain. When it aborts, the qube loses all
of its emulated devices and stops working. Nothing outside the qube is affected.

## Where

| | |
|---|---|
| Code | QEMU `hw/usb/hcd-ehci.c`, `ehci_execute()`. Upstream code, not a Qubes patch; the call dates from `e59928b3d1` (2012). |
| Qubes R4.3.2 | `xen-hvm-stubdom-linux` 4.3.4: QEMU 9.0.2 with the `release4.3` patch queue at `45b6b86` |
| Qubes `main` | `qubes-vmm-xen-stubdom-linux` 4.4.0 at `33cfacf`: QEMU 11.1.3 with the `main` patch queue |
| Upstream | QEMU master `20c0565dea` (v11.2.0-rc4, 11 Dec 2026), still the head after a `git fetch` on 13 Dec 2026 |
| Reachable from | every HVM qube. libxl adds `-device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0` (Qubes libxl patch 1006) and nothing unplugs them; see `../devset/DEVICE-SET.md`, recorded live on bare-metal R4.3.2. |

## Threat model

The attacker is kernel-level code in an HVM qube and the victim is that same qube, so no boundary
is crossed: a qube that runs kernel code can always crash itself. QEMU's own policy agrees
(`docs/system/security.rst` on master): an assert or abort that needs guest kernel privileges is "a
self inflicted denial of service. These will **not** be treated as security flaws, at most
hardening bugs." If it were ever filed, the title suffix would be `[bug:low]`.

## How it was found

The campaign hit it twice in the `ehci-tablet` target: `crash-0d4cd798...` on the R4.3 build that
carries the tracker's fixes (wave 1) and `crash-ec230239...` on the `main` build (wave 2). Both
artifacts, the qtest trace the first one produced and its replay are in `fuzzer-origin/`. The
reproducers below were cut down from that trace by hand to 23 commands.

## Reproducer

`poc/ehci-setup-ep1.qtest` enables the EHCI PCI function, resets port 0 (the tablet), points the
asynchronous list at one queue head for device 0 endpoint 1 with one qTD whose token is `0x280`
(active, PID code 2), and starts the controller. `poc/ehci-reserved-pid-ep1.qtest` uses token
`0x380` (PID code 3). `poc/ehci-control-in-ep1.qtest` uses `0x180`, a normal IN token, as a control.

```
python3 poc/qtest-replay.py --timeout 20 --gdb poc/ehci-setup-ep1.qtest \
  qemu-system-i386 -display none -machine accel=qtest -m 512M \
  -machine pc -nodefaults -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0 -L <pc-bios>
```

`poc/run-qtest.sh <build> <script> <out> <qemu args>` is the wrapper that produced every file in
`poc/outputs/` (headers record host, boot_id, binary sha256 and QEMU version). `qtest-replay.py`
sends one command at a time and waits for QEMU's answer, as libqtest does.

## Results

Exit status 1 is the ASan abort report after the assertion; 0 means QEMU answered every command
and exited normally. Per-run detail: `poc/results-table.md` and `poc/outputs/`.

| Build | valid IN token, ep 1 (control) | SETUP, ep 1 | reserved PID, ep 1 |
|---|---|---|---|
| R4.3.2 as shipped (9.0.2 + `release4.3` queue), stock | exit 0 | exit 1, assertion | exit 1, assertion |
| same + fix | exit 0 | exit 0, rejected | exit 0, rejected |
| R4.3.2 + the tracker's published fixes (`r43fix`), stock | exit 0 | exit 1, assertion | exit 1, assertion |
| same + fix | exit 0 | exit 0, rejected | exit 0, rejected |
| Qubes `main` (11.1.3 + `main` queue), stock | exit 0 | exit 1, assertion | exit 1, assertion |
| same + fix | exit 0 | exit 0, rejected | exit 0, rejected |
| upstream master `20c0565dea`, stock | exit 0 | exit 1, assertion | exit 1, assertion |
| same + fix | exit 0 | exit 0, rejected | exit 0, rejected |

To show that the fix rejects only the bad PIDs, the same cases ran again with QEMU's
`usb_ehci_guest_bug` and `usb_ehci_packet_action` trace events on the R4.3 and master builds
(`poc/outputs-trace/`). With the fix, the SETUP case logs:

```
usb_ehci_packet_action q .. p ..: alloc
usb_ehci_guest_bug guest queued token with invalid pid
usb_ehci_packet_action q .. p ..: free
```

The IN control logs `alloc`, `process`, `free` on stock and fixed builds alike, and never the new
message. On the 9.0.2 builds the control also prints `processing error - resetting ehci HC` right
after the packet is processed, identically in stock and fixed runs, so the fix does not cause it.
11.1.3 and master log the same message only with `-d guest_errors` (`qemu_log_mask(LOG_GUEST_ERROR,
...)`), which is why it is missing there.

## Fix

`patch/0001-hw-usb-hcd-ehci-reject-invalid-qTD-PID-before-usb_ep.patch` is a git format-patch on
master `20c0565dea`; it also applies to 9.0.2 and 11.1.3 (with line offsets). `ehci_execute()`
checks the PID before it uses it and treats a bad one like its other guest errors: it returns -1,
so `ehci_advance_state()` resets the controller, which is QEMU's existing reaction to a guest bug
in this function. This is the EHCI counterpart of the OHCI and UHCI fixes for the same assertion:
`3c3c233677` ("hw/usb/hcd-ohci: Fix #1510, #303: pid not IN or OUT") and `d0af3cd027`
("hw/usb/hcd-uhci: don't assert for SETUP to non-0 endpoint", CVE-2024-8354, QEMU issue 2548).
The reserved PID is rejected on endpoint 0 too, where it used to end in a STALL; nothing valid
uses that code.

## Regression check

QEMU's own `tests/qtest/usb-hcd-ehci-test` (q35 with ICH9 EHCI and UHCI companions and a
usb-tablet) passes 6 of 6 on every stock and fixed build: `regression/usb-hcd-ehci-test.on-*.txt`.

## Duplicate check

- Tracker (`/srv/qubes-lab/tracker` at `0552b45`): no hit for `usb_ep_get`, `ehci_get_pid` or
  `ehci_verify_pid` outside context lines. Tracker patch p3-qemu-902/0007 changes EHCI DMA error
  handling only.
- Upstream: `ehci_execute()` on master is unchanged. QEMU issue 2548 and CVE-2024-8354 cover UHCI
  (fixed), commit `3c3c233677` covers OHCI; no EHCI report or fix was found (web search, 13 Dec).
- The `usb_handle_packet()` direction check added upstream on 4 Dec 2026 (`1ec51a500b`) runs after
  `usb_ep_get()`, so it does not stop this assertion; master still aborts.

## Where it belongs, and why it is not sent

The bug and the fix belong to upstream QEMU, not to Qubes' stubdom patch queue. Nothing is queued
for posting:

- It is not a security issue under the Qubes threat model or under QEMU's (see above). It was
  found by fuzzing, no user has reported it, so it stays in the tracker
  (EXP-RULES, qubes-devel steer).
- QEMU's contribution policy on master (`docs/devel/llm-usage.rst`, relaxed on 27 May 2026) still
  requires commit messages, issue descriptions and all communication with maintainers to be
  written by a human, and requires fuzzer findings to be filed by a human. A `Signed-off-by` may
  not be anonymous (`docs/devel/code-provenance.rst`). Our rules leave no exception for
  non-security fixes, so the patch and reproducers wait in the tracker for anyone who wants to
  take them over. Verbatim policy excerpts: `../verification/qemu-policy-excerpts.md`.

## Evidence tier and limits

Real QEMU binaries, built with ASan and UBSan from the shipped QEMU 9.0.2 tarball plus the Qubes
`release4.3` patch queue, from 11.1.3 plus the `main` queue, and from upstream master, driven with
qtest on aws2 (`qubes-lab-aws2`, boot_id `03c1f25f-f96a-42fc-a8fb-568056a3ad7b`). The Qubes GUI
display backend and Xen are not part of these builds (`../campaign/scripts/build.sh`); neither is
on this code path. Not run inside a live Qubes HVM. The device set it needs was confirmed live on
bare-metal R4.3.2 (`../devset/`). A live run would be needed before any submission.
