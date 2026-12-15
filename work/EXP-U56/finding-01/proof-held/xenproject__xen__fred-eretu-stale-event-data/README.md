# Xen 4.22 with FRED: a PV guest can receive another guest's page-fault addresses

When Xen uses FRED, a page fault on the return to a PV guest reaches the guest with the event data of the last PV event on that CPU, not with its own address. So one PV guest can receive another guest's page-fault address as its own `%cr2`.

**Security grounds.** The kernel of any 64-bit PV guest, with one vCPU and no privileges, can read event data that Xen recorded for other PV domains on the same physical CPU. It needs only its own LDT and return frames, and the data includes page-fault addresses, which reveal memory layout. This needs Xen 4.22 with FRED in use, which is the default on AMD CPUs that have FRED (Zen 6). The Xen documentation calls FRED fully supported there. On an emulated FRED CPU, one PV guest received another PV guest's page-fault address in 272 of 50,000 returns, and 0 times with a one-line fix. It hasn't been run on real FRED hardware.

| | |
|---|---|
| Affected code | `handle_eretu_event()` in `xen/arch/x86/traps.c`: 4.22.0 and 4.22.1 (line 2578), `staging` at `e1b61f9f54` (line 2552); 4.21.1 to 4.21.3 have the same line, with FRED off unless `fred=1` |
| Run on | Xen 4.22.0 built from `RELEASE-4.22.0`, booted in Bochs on an emulated CPU with FRED; for the two-guest test with the dom0 kernel and Xen 4.22 tools of the Qubes OS R4.4 development build |
| Not run | real FRED hardware, so also no Qubes OS R4.4 machine with FRED (its hypervisor and dom0 kernel did run in the emulator) |

## Am I affected?

Run in dom0:

```
xl dmesg | grep 'event delivery'
```

`Using FRED event delivery` means this Xen takes the affected path whenever a return to a PV domain faults. `Using IDT event delivery` means it doesn't. Only PV domains take part, as the leaking side or the receiving side: dom0, stub domains and PV guests. HVM and PVH guests leave through VM exits and never write the slot.

## Workaround

Add `fred=0` to the Xen command line and reboot. Xen then uses IDT delivery, which takes the fault address from `%cr2`. After the reboot the command above prints `Using IDT event delivery`. Both tests below pass with `fred=0` on the same emulated CPU.

## What goes wrong

`handle_eretu_event()` runs when the ERETU instruction faults on the way back to a PV guest, for example because the guest's code segment is in an LDT page that Xen hasn't mapped yet. It rewrites the guest frame so that the fault is passed to the guest as if it had happened there. Its comment says it copies the exception information from the current frame onto the interrupted frame, and the four assignments after it do that. The event-data line copies the other way:

```c
*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);   /* 4.22.0 line 2578 */
gregs->ssx = (regs->ssx & ~0xffff) | gregs->ss;
gregs->csx = (regs->csx & ~0xffff) | gregs->cs;
gregs->error_code   = regs->error_code;
gregs->entry_vector = regs->entry_vector;
```

The guest frame's event data lives in the per-CPU `struct cpu_info`, and FRED writes it on every event a PV vCPU takes from ring 3. `entry_from_pv()` then reads that slot and passes it to `handle_PF()` as the fault address (line 2358). A context switch saves only the register frame (`domain.c` lines 2111 and 2127), so the slot still holds the event data of whichever PV vCPU last entered Xen from ring 3 on this CPU. That can be a page-fault address, pending `#DB` bits, NMI source bits or `XFD_ERR`. It is never memory contents.

A fix has to copy the event data from the fault frame to the guest frame, like the four assignments after it. The IDT path reads `%cr2` instead and isn't affected.

PV guests that run code from LDT segments (16-bit code under Wine or dosemu) also see this as spurious page faults, because Xen can no longer map the LDT page and retry.

## How it was shown

Three [XTF](https://xenbits.xen.org/gitweb/?p=xtf.git) tests (sources in `tests/`). The first two run as dom0:

- `pv-ldt-return` drops the LDT shadow mapping and returns to a user code segment in the LDT. With a writable LDT page Xen must reflect a `#PF` at the LDT address (0x110000). With a read-only page the return must succeed with no fault.
- `pv-ldt-return-2vcpu` makes the same return 20,000 times on vCPU0 with a read-only LDT page. Meanwhile vCPU1, on the same physical CPU, spins on a `#PF` at 0x5ec7e7000000 and never makes a hypercall.

The third runs as two PV guests, which `xl` creates from a Linux dom0 on the same physical CPU:

- `pv-ldt-return-xdom` makes the same return 50,000 times with a read-only LDT page. Meanwhile `pv-pf-spin`, in the other guest, spins on a `#PF` at 0x1dead0000000 and never makes a hypercall.

Bochs emulates FRED with its `wildcat_lake` CPU model, here with one CPU (commit [`1a795b1c94c3`](https://github.com/bochs-emu/Bochs/commit/1a795b1c94c38f9a3404b539eacf23264bf4d2f4)). Xen prints `Using FRED event delivery` and also enables shadow stacks and IBT. Xen 4.22.0 was built three times from one tree: stock, with the line's two sides swapped (a test-only change, `build/swapped-line-test-only.diff`), and swapped back.

| Test | Stock, FRED | Swapped, FRED | Swapped back, FRED | Stock, `fred=0` |
|---|---|---|---|---|
| `pv-ldt-return` | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 |
| `pv-ldt-return-2vcpu`: faults in 20,000 returns, with vCPU1's address | FAILURE: 20,000, 375 | SUCCESS: 0, 0 | FAILURE: 20,000, 375 | SUCCESS: 0, 0 |
| `pv-ldt-return-xdom`: faults in 50,000 returns, with the other guest's address | FAILURE: 50,000, 272 | SUCCESS: 0, 0 | FAILURE: 50,000, 430 | SUCCESS: 0, 0 |

Bochs calls its FRED emulation experimental, but the FRED arms differ only in Xen's one line, so that line is what flips the result. The value is usually 0: that is the event data of the guest's own SYSCALL for the iret hypercall. It is the address of the other vCPU or guest when the returning vCPU is descheduled between that hypercall and the ERETU. In the vCPU tests the swapped-back runs repeat the stock numbers exactly. The two-guest test depends on timing. The swapped-back image differs from stock in its build time stamp and build ID, so it boots with slightly different timing and gives 430 instead of 272. `test-pv64-example` and `test-pv64-selftest` pass with FRED on, stock and swapped.

The hypervisor of the R4.4 development build (`xen-hypervisor-4.22.0-1.18`) fails all three tests on the emulated FRED CPU: 79 of 50,000 returns in the two-guest test carry the other guest's address. With `fred=0` it passes both vCPU tests.

Qubes OS machines without FRED pass `pv-ldt-return` with `Using IDT event delivery`. That was checked on the R4.4 development build of Xen 4.22.0 and on R4.3.2, which ships Xen 4.19.6.

<details>
<summary>Stock 4.22.0, FRED, pv-ldt-return</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment
Phase 1: writable LDT page
  vec 14, ec 0x4, cr2 0000000000000000 (LDT at 0000000000110000)
Fail: control fault doesn't carry the LDT address
Phase 2: read-only LDT page
  vec 14, ec 0x4, cr2 0000000000000000 (LDT at 0000000000110000)
Fail: fault on return to a valid LDT code segment
Test result: FAILURE
```
</details>

<details>
<summary>Swapped line, FRED, pv-ldt-return</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment
Phase 1: writable LDT page
  vec 14, ec 0x4, cr2 0000000000110000 (LDT at 0000000000110000)
Phase 2: read-only LDT page
Test result: SUCCESS
```
</details>

<details>
<summary>Stock 4.22.0, FRED, pv-ldt-return-2vcpu</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, two vCPUs
  20000 returns, 20000 faults: cr2 0: 19625, cr2 = vCPU1 marker 0x5ec7e7000000: 375, other: 0 (last 0000000000000000)
  vCPU1 page faults: 228932
Fail: vCPU0 got vCPU1's page-fault address as %cr2
Test result: FAILURE
```
</details>

<details>
<summary>Swapped line, FRED, pv-ldt-return-2vcpu</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, two vCPUs
  20000 returns, 0 faults: cr2 0: 0, cr2 = vCPU1 marker 0x5ec7e7000000: 0, other: 0 (last 0000000000000000)
  vCPU1 page faults: 125053
Test result: SUCCESS
```
</details>

<details>
<summary>Stock 4.22.0, fred=0, pv-ldt-return-2vcpu</summary>

```
(XEN) Using IDT event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, two vCPUs
  20000 returns, 0 faults: cr2 0: 0, cr2 = vCPU1 marker 0x5ec7e7000000: 0, other: 0 (last 0000000000000000)
  vCPU1 page faults: 134929
Test result: SUCCESS
```
</details>

<details>
<summary>Stock 4.22.0, FRED, pv-ldt-return-xdom (output of the receiving guest)</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, across domains
  50000 returns, 50000 faults: cr2 0: 49728, cr2 = other domain's marker 0x1dead0000000: 272, other: 0 (last 0000000000000000)
Fail: got another domain's page-fault address as %cr2
Test result: FAILURE
```
</details>

<details>
<summary>Swapped line, FRED, pv-ldt-return-xdom</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, across domains
  50000 returns, 0 faults: cr2 0: 0, cr2 = other domain's marker 0x1dead0000000: 0, other: 0 (last 0000000000000000)
Test result: SUCCESS
```
</details>

<details>
<summary>R4.4 development hypervisor, FRED, pv-ldt-return-xdom</summary>

```
(XEN) Using FRED event delivery
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, across domains
  50000 returns, 50000 faults: cr2 0: 49921, cr2 = other domain's marker 0x1dead0000000: 79, other: 0 (last 0000000000000000)
Fail: got another domain's page-fault address as %cr2
Test result: FAILURE
```
</details>

Every run's full serial log, Bochs configuration, GRUB entry and metadata (image hashes, Xen command line, times) is in `logs/<arm>-<test>-fred<0|1>/`, and for the two-guest test in `logs/xdom-<arm>-fred<0|1>/`. In those names `fixed` is the swapped line and `reverted` is the line swapped back. The `r44dev` runs use the hypervisor of the R4.4 development build.

## Reproduce

You need git, gcc, g++, make, `grub-mkrescue` with the BIOS modules (`grub-pc-bin`) and `xorriso`. The two-guest test also needs cpio and a static busybox.

1. Build Bochs into the current directory: `sh scripts/bochs-build.sh`.
2. Build Xen 4.22.0 (`RELEASE-4.22.0`, any configuration with `CONFIG_PV=y`) and copy `xen/xen.gz` to `arms/xen-4.22.0-stock.gz`. For the other arms, build again with the line swapped (`build/swapped-line-test-only.diff`) and copy to `arms/xen-4.22.0-fixed.gz`. Then undo the change, build once more and copy to `arms/xen-4.22.0-reverted.gz`.
3. Copy `tests/pv-ldt-return` and `tests/pv-ldt-return-2vcpu` into an XTF checkout (tested at `453490df6f65`), run `make`, and copy `test-pv64-pv-ldt-return` and `test-pv64-pv-ldt-return-2vcpu` to `xtf/`.
4. Run the tests, each in under a minute:

```
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return 1 600
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return-2vcpu 1 600 2
sh scripts/bochs-run.sh fixed test-pv64-pv-ldt-return-2vcpu 1 600 2
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return-2vcpu 0 600 2
```

The script boots Xen with `fred=<0|1>` and the test as dom0 from a GRUB image, waits for `Test result:` on the serial port and prints the result lines. `scripts/bochs-batch.sh` and `scripts/bochs-batch-2vcpu.sh` run all the arms above.

5. For the two-guest test, run `sh scripts/collect-dom0-bundle.sh` as root in a dom0 with Xen 4.22 tools (here the Qubes OS R4.4 development build) and copy the bundle over. Copy `tests/pv-pf-spin` and `tests/pv-ldt-return-xdom` into the XTF checkout and run make. Then `sh scripts/mk-xdom-initramfs.sh <bundle> <XTF checkout>/tests` writes the dom0 kernel and the initramfs into `xdom/`.
6. Run the two-guest arms, each in under two minutes:

```
sh scripts/bochs-xdom-run.sh stock 1 2400
sh scripts/bochs-xdom-run.sh fixed 1 2400
sh scripts/bochs-xdom-run.sh stock 0 2400
```

The script boots Xen, the dom0 kernel and the initramfs. Its `/init` (`scripts/xdom-init`) starts the Xen daemons, creates both guests with xl and prints the console of the receiving guest. `scripts/bochs-batch-xdom.sh` runs all the arms, and the R4.4 hypervisor too when `arms/xen-4.22.0-r44dev.gz` exists.

These two-guest steps were run once as written, with an initramfs rebuilt by these scripts. Stock with FRED gave 500 of 50,000 returns with the other guest's address (`logs/xdom-stock-fred1-published-steps/`). The count varies with timing, and any count above 0 shows the leak.

The hashes of the Xen images used here are in `build/xen-arms.sha256`, and those of the two-guest inputs in `build/xdom-inputs.sha256`.

Models used: finding, tests, emulator runs and this page by Claude Opus 5.5, log recheck by Gemini 4 Neon (refusal fallback), verification by VERIFIER_MODELS.

Written with AI assistance.
