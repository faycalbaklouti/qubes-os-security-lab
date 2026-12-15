# QSTUB-02: lsi53c895a unplug use-after-free, reproduced on unmodified QEMU

A guest that drives an emulated LSI 53C895A SCSI controller can make the controller's own SCRIPTS
engine write to a PCI unplug port. QEMU then unplugs the controller in the middle of the SCRIPTS
run and frees its SCRIPTS timer, but the SCRIPTS loop keeps going and re-arms the freed timer. That
is a heap use-after-free in QEMU. Advisory 30 listed this as QSTUB-02 from source review only; this
folder adds a 32-line reproducer, a test on unmodified upstream code, with the fix and with the fix reverted, and results for the
Qubes R4.3 and R4.4 stubdomain QEMU builds.

This is not a security issue under the Qubes threat model. The attacker is the qube's own kernel,
and only that qube's own stubdomain QEMU is affected. Default Linux HVMs also unplug the LSI
controller at the start of boot, before any code an attacker controls runs, so the path exists only
in non-default HVMs (a qube that boots its own kernel and has a read-only or `sd*` disk attached).
Upstream QEMU doesn't treat `lsi53c895a` as a security boundary either (it has no `.secure = true`).

## Results

The reproducer ejects the controller through the PIIX4 ACPI hotplug register (`0xae08`) from a
SCRIPTS memory move. It needs no Xen and no test hooks, so it runs on a stock `qemu-system-i386`.
The `+ clock step` column adds a 0.5 s pause and nine `clock_step` commands at the end, which lets
QEMU's RCU thread free the unplugged device and lets the SCRIPTS timer fire.

| QEMU build (ASan + UBSan, clang 18.1.3) | Reproducer | + clock step |
|---|---|---|
| upstream master `20c0565dea` (v11.2.0-rc4), unmodified | use-after-free, 3/3 runs | use-after-free, 3/3 runs |
| same + QSTUB02-REPRO fix (`patch/`) | clean, 3/3 runs | clean, 3/3 runs |
| same tree with the fix reverted (`patch -R`, file identical to master) | use-after-free, 3/3 runs | not run |
| 11.1.3 + Qubes `main` patch queue (R4.4 stubdomain) | use-after-free | use-after-free |
| same + QSTUB02-REPRO fix | clean | clean |
| 9.0.2 + Qubes `release4.3` patch queue (R4.3.2 as shipped) | clean | use-after-free |
| same + the tracker's fixes, including `11326c` | clean | clean |

On master and 11.1.3 the error is the same every time:

```
==3776835==ERROR: AddressSanitizer: heap-use-after-free on address 0x50400002207c at pc 0x5dc95bc2e401 bp 0x7ffc015ee400 sp 0x7ffc015ee3f8
READ of size 4 at 0x50400002207c thread T0
    #0 0x5dc95bc2e400 in timer_mod util/qemu-timer.c:500:40
    #1 0x5dc95aa15511 in lsi_execute_script hw/scsi/lsi53c895a.c:1125:9
0x50400002207c is located 44 bytes inside of 48-byte region [0x504000022050,0x504000022080)
freed by thread T0 here:
    #1 0x5dc95a9187c1 in pci_qdev_unrealize hw/pci/pci.c:1518:9
    #8 0x5dc95a25753b in acpi_pcihp_eject_slot hw/acpi/pcihp.c:215:21
    #17 0x5dc95aa08139 in lsi_memcpy hw/scsi/lsi53c895a.c:1062:9
    #18 0x5dc95aa08139 in lsi_execute_script hw/scsi/lsi53c895a.c:1539:13
```

The freed object is the controller's `QEMUTimer`: `lsi_scsi_exit()` frees it during the unplug,
SCRIPTS keep running from the stack, and after `LSI_MAX_INSN` (500) empty instructions the loop
calls `timer_mod()` on it. On 9.0.2 `lsi_scsi_exit()` only calls `timer_del()`, so the first replay
is clean, but the SCRIPTS loop re-arms the timer with a pointer to the unplugged device. QEMU's RCU
thread frees the device a moment later, and when the timer fires, `scripts_timer_cb()` writes 4
bytes into the freed 12 KB `LSIState` (`outputs/r43-clock.txt`).

The same results came from QEMU's own fuzzer binary with Xen's `xen-platform` unplug port (`0x10`)
as the second route: the use-after-free on master and 11.1.3, clean with the fixes
(`outputs/fuzz-binary-routes.txt`). That route needs a small test-only change that lets the
`xen-platform` device start without Xen, so the plain reproducer above uses the ACPI route.

## How to reproduce

```
qemu-system-i386 -display none -machine accel=qtest -m 512M -machine pc -nodefaults \
  -device lsi53c895a,addr=3 \
  -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,readonly=on,id=s0 \
  -device scsi-hd,drive=s0,scsi-id=3
```

started through `reproducer/qtest-lockstep-sleep.py reproducer/qstub02-acpi.qtest <qemu-system-i386> <args above>`
(`reproducer/run.sh`). The script sends one qtest command at a time and waits for QEMU's answer, as
libqtest does. Build QEMU with `--enable-asan --enable-ubsan`; without a sanitizer the bug usually
shows no symptom.

The trace sets up the controller's BARs, sets `DMODE.DIOM` so that SCRIPTS write to I/O space,
writes a three-word SCRIPTS memory move into guest memory (2 or 4 bytes from guest memory to I/O
port `0xae08`), puts the slot bit `1 << 3` at the source address and starts SCRIPTS by writing
`DSP`. It was written by hand from QEMU's source, not found by fuzzing.

## Must keep working

With the fix, QEMU's own LSI tests pass on master: `fuzz-lsi53c895a-test` 3/3 (all earlier LSI
fuzzer regressions), `cdrom-test` 6/6 including `/i386/cdrom/boot/lsi53c895a` (SeaBIOS boots from
a CD through the LSI SCRIPTS engine) and `hd-geo-test` 10/10 (`qtests/`).

## What was not tested

Nothing here ran in a live Qubes HVM. The evidence tier is real QEMU builds under qtest with ASan
and UBSan. A live run would need a non-default HVM with the LSI controller left plugged in, and the
result would only show the attacking qube's own stubdomain crashing.

## Versions

- QEMU master `20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746` (v11.2.0-rc4).
- QEMU 9.0.2 and 11.1.3 release tarballs, signatures checked against the key in
  `qubes-vmm-xen-stubdom-linux/keys/qemu`.
- `qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b8687b08`, `main` `33cfacfd50a1`.
- Tracker fixes from tracker commit `3dd87dd152b3`.
- Fix tested: QSTUB02-REPRO's `0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch` (`patch/`).
- Ubuntu 24.04 build host, clang 18.1.3, `-fsanitize=address,undefined`.

Models used: finding by source review for advisory 30, reproducer and verification by Claude Opus 5.5 and Gemini 4 Neon, patch by Gemini 4 Carbon, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
