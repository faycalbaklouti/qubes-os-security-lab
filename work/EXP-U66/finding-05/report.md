# OpenBSD kernel <version>: qvhci(4) double-completion race remains unfixed; normal USB attach works live

Kind: bug, low (carry-forward of drop 1 source/disassembly lead, plus live USB attach verification; tracker note only).

## What breaks

`openbsd/kernel/qvhci/qvhci.c` is unchanged in tester drop 2 (`qubes-vm-kernel-xen-<version>`). Both `qvhciwrite()` and the oversized-transfer error path in `qvhciread()` still drop `splusb` via `splx(s)` before calling `qvhci_complete(qx, ...)`.

Because `qvhci_timeout()` is scheduled with `timeout_set()` (softclock interrupt context), `splx(s)` can synchronously dispatch an expired transfer timeout on the same CPU, removing `qx` from `sc_pend` with `DIAGNOSTIC` `TAILQ_REMOVE` `-1` poisoning and handing `xfer` back to the USB stack. Calling `qvhci_complete()` immediately afterward operates on the poisoned/completed transfer and can panic the OpenBSD guest kernel. Because a guest-only kernel panic is DoS-only under the Qubes threat model and requires opt-in `qvm-usb attach`, this stays a low-priority bug.

## Evidence

Disassembly of drop 2's shipped `/bsd.xen` (`4b9954b4...`, `logs/check_bsd_xen_disas.txt`):

```
qvhciwrite:
  ffffffff81cc345e: call spllower
  ffffffff81cc346f: call qvhci_status
  ffffffff81cc3482: call qvhci_complete

qvhci_complete:
  ffffffff81cc2b62: movq $0xffffffffffffffff,0x110(%r14)
  ffffffff81cc2b6d: movq $0xffffffffffffffff,0x108(%r14)
```

Live end-to-end USB attach test (`logs/raw/C2-clip-audio-usb.log`, `logs/raw/C3-clip-usb-listener.log`): attaching a Linux ConfigFS virtual USB mass-storage gadget (`dummy_hcd` + `usb_f_mass_storage` + `usbip-host`) to an OpenBSD drop 2 app qube via `qvm-usb attach` created `/dev/qvhci` (`c 104, 0`, mode `0600`), enumerated `umass0` and `sd3`, read the 32-byte sector-0 test marker from `/dev/rsd3c` (verbatim in `logs/raw/C3-clip-usb-listener.log`), and detached cleanly via `qvm-usb detach`. No crash test was attempted.

## Suggested fix

Keep `TAILQ_REMOVE`, `qx->id = 0`, `timeout_del`, and `usb_transfer_complete` inside the same `splusb` critical section as the lookup in both `qvhciwrite()` and `qvhciread()`.

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
