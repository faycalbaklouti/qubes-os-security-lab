# Xen 4.22 with FRED: a PV guest can receive other domains' page-fault addresses

Xen can give a 64-bit PV guest a stale page-fault address when FRED is in use and the return to that guest faults. An attacker who controls the kernel of an unprivileged PV guest can use this to receive page-fault addresses of other domains on the same CPU, including dom0's kernel and user-space addresses. This was shown in an emulator, not on real FRED hardware.

**Security grounds.** The guest needs no privileges, only one vCPU, its own LDT and the iret hypercall. Each faulting return hands it the event data of the last ring-3 event on that physical CPU. That is usually an event of the guest itself. It is the event of another PV vCPU when that vCPU took a ring-3 event on the CPU more recently, for example while the guest was descheduled. The tests showed page-fault addresses only.

FRED is on by default on AMD CPUs that have it (Zen 6), and the [Xen documentation](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/docs/misc/xen-command-line.pandoc#L1259-L1268) calls it fully supported there. On Intel it is opt-in with `fred=1` and documented as tech preview, not security supported. The runs used an emulated Intel CPU with `fred=1`. From reading the code, the path is the same on AMD, but AMD wasn't tested. In the emulator, an unprivileged PV guest received 12 of dom0's page-fault addresses in 250,000 returns. Among them were dom0 kernel addresses and an address in a randomized mapping of a dom0 process. With the faulty line swapped, or with `fred=0`, it received none.

**Qubes OS.** Qubes OS R4.4, still in development, runs Xen 4.22 with dom0 and the stub domains in PV mode. A compromised PV qube, or a stub domain whose device model was compromised, could receive dom0's page-fault addresses this way on a machine with FRED. Normally a stub domain can reach only the HVM qube it serves. In the emulator, the hypervisor and dom0 kernel of the R4.4 development packages showed the leak. It wasn't tested on an installed Qubes OS system with FRED hardware. Qubes OS R4.3 runs Xen 4.19.6, which doesn't have this code.

| | |
|---|---|
| Affected code | `handle_eretu_event()` in `xen/arch/x86/traps.c`, added by 99edc6c2a0f5 ("x86/pv: ERETU error handling"). Line 2578 in 4.22.0, 4.22.1 and stable-4.22, line 2552 in staging at 217b999d4264. Line 2576 in 4.21.1 to 4.21.3 and stable-4.21 through the backport 6ad825078ee9, where FRED is off by default |
| Run on | Bochs with FRED emulation (Intel `wildcat_lake` model, `fred=1`): Xen 4.22.0 and staging built from source, and the hypervisor of the Qubes OS R4.4 development package xen-hypervisor-4.22.0-1.18 |
| Not run | real FRED hardware, FRED on AMD (emulated or real), an installed Qubes OS system with FRED |

## Am I affected?

Run in dom0:

```sh
sudo xl dmesg | grep 'event delivery'
```

If your Xen is one of the affected versions in the table and prints `Using FRED event delivery`, it takes the affected path whenever a return to a PV domain faults. `Using IDT event delivery` means it doesn't. Only PV domains take part, on either side: dom0, stub domains and PV guests. HVM and PVH guests leave through VM exits and never write the per-CPU slot involved.

## Workaround

Add `fred=0` to the Xen command line and reboot. Xen then uses IDT delivery, which takes the fault address from `%cr2`. After the reboot the command above prints `Using IDT event delivery`. Every test below passes with `fred=0` on the same emulated CPU.

## What goes wrong

`handle_eretu_event()` runs when the ERETU instruction faults on the way back to a PV guest, for example because the guest's code segment is in an LDT page that Xen hasn't mapped yet. It rewrites the guest frame so that the fault reaches the guest as if it had happened there. The comment before the copy says it copies the exception information from the current frame back onto the interrupted frame. The four assignments after the copy follow that direction, but the event-data line copies the other way ([4.22 source](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/xen/arch/x86/traps.c#L2578-L2582)):

```c
*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);   /* 4.22.0 line 2578 */
gregs->ssx = (regs->ssx & ~0xffff) | gregs->ss;
gregs->csx = (regs->csx & ~0xffff) | gregs->cs;
gregs->error_code   = regs->error_code;
gregs->entry_vector = regs->entry_vector;
```

The event data of the guest frame lives in the per-CPU `struct cpu_info`, and FRED writes it on every event a PV vCPU takes from ring 3. `entry_from_pv()` reads that slot and passes it to `handle_PF()` as the fault address. A context switch saves only the register frame, so the slot still holds the event data of whichever PV vCPU last entered Xen from ring 3 on this CPU.

The [comment on the event-data structure](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/xen/arch/x86/include/asm/cpu-user-regs.h#L103-L113) lists what event data holds. For a page fault it is the fault address, and for a debug exception the pending debug bits. For an NMI it is the NMI source bitmap, and for an XFD-induced device-not-available exception the XFD error. So the stale value can be any of these. Only page-fault addresses were observed.

A fix has to copy the event data from the fault frame to the guest frame, like the four assignments after it. From reading the code, `entry_from_pv()` is reached only from `entry_FRED_R3`, after a hardware event from ring 3 or after this redirect. So that one change should cover every reader. The IDT path reads `%cr2` and isn't affected.

The same bug breaks PV guests that run code from LDT segments: a valid return to an LDT code segment faults, as the second phase of the one-vCPU test shows. Xen sees the wrong address, so it can't map the LDT page and retry.

## How it was shown

All FRED tests ran in Bochs, which emulates FRED with its `wildcat_lake` CPU model, here with one CPU (commit [`1a795b1c94c3`](https://github.com/bochs-emu/Bochs/commit/1a795b1c94c38f9a3404b539eacf23264bf4d2f4)). Xen prints `Using FRED event delivery`. Xen 4.22.0 was built three times from one tree: stock, with the two sides of that one assignment exchanged (a test-only change, called "swapped" below), and swapped back. There are two separate sets of runs. The second set rebuilt Xen and the XTF tests itself but reused the dom0 kernel and tools of the first. It also built staging and added the dom0 test. The emulation host had KSM on.

The tests are [XTF](https://xenbits.xen.org/gitweb/?p=xtf.git) tests (sources in [`tests/`](tests/)):

- `pv-ldt-return` drops the LDT shadow mapping and returns to a user code segment in the LDT. With a writable LDT page Xen must reflect a `#PF` at the LDT address (0x110000). With a read-only page the return must succeed with no fault.
- `pv-ldt-return-2vcpu` makes the same return 20,000 times on vCPU0 with a read-only LDT page. Meanwhile vCPU1, on the same physical CPU, spins on a `#PF` at 0x5ec7e7000000 and never makes a hypercall.
- `pv-ldt-return-xdom` makes the same return 50,000 times in one PV guest. Meanwhile `pv-pf-spin` spins on a page fault at 0x1dead0000000 in another PV guest. Both guests are created with xl by a Linux dom0 that has the Qubes OS R4.4 kernel and Xen 4.22 tools.
- The dom0 test runs `dom0-victim` in that dom0. It keeps faulting in two 16 MiB mappings, one at the fixed address 0x2cafe0000000 and one placed by ASLR. One unprivileged PV guest, `pv-fred-leak-probe` with one vCPU, makes 250,000 returns. It counts every non-zero `%cr2` it gets and records up to 32 distinct values. No other guest runs.

The first two run as dom0, but they use only hypercalls that any PV guest has. They set their own LDT, change their own page mappings, start their own second vCPU and return with the iret hypercall.

| Test | Stock, FRED | Swapped, FRED | Swapped back, FRED | Stock, `fred=0` |
|---|---|---|---|---|
| `pv-ldt-return` | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 |
| `pv-ldt-return-2vcpu`: returns with the address of vCPU1 | 375 of 20,000 | 0 (no faults) | 375 of 20,000 | 0 (no faults) |
| `pv-ldt-return-xdom`: returns with the address of the other guest | 272 of 50,000 | 0 (no faults) | 430 of 50,000 | 0 (no faults) |
| dom0 test: dom0 addresses received | 12 of 250,000 | 0 (no faults) | 14 of 250,000 | 0 (no faults) |

The first three rows are from the first set, and the second set gave the same results for the first two tests. In the two-guest test the second set got 409 of 50,000 on stock and 206 on the build swapped back. The dom0 row is from the second set. Of the 12 addresses on stock, 10 are dom0 kernel addresses (0xffff8880...), one is in the randomized mapping and one in the fixed mapping.

The second set also built staging at 3ddf525d3708, whose `handle_eretu_event()` is the same as at 217b999d4264. The staging logs show only the version string 4.23-unstable, and the commit comes from the build record of the second set. There the one-vCPU test fails, and 3 of 20,000 two-vCPU returns carry the address of vCPU1.

The R4.4 development hypervisor fails every test. In the two-vCPU test, 1 of 20,000 returns carried the address of vCPU1 in each set. In the two-guest test, 79 of 50,000 returns carried the marker of the other guest in the first set, and 77 in the second. The second set also saw one other non-zero value, 0x22f59000. In the dom0 test, 64 of 250,000 returns carried a non-zero value, and the 32 values the test recorded were all dom0 addresses. With `fred=0` it passes the one-vCPU and two-vCPU tests.

The value is usually 0: that is the event data of the guest's own SYSCALL for the iret hypercall. It is an address of another domain when the returning vCPU was descheduled between that hypercall and the ERETU, and another PV vCPU took a page fault from ring 3 meanwhile. So the counts depend on timing. Bochs calls its FRED emulation experimental, but the FRED arms differ only in one line of Xen, so that line is what flips the result.

On the swapped build with FRED, the XTF example and selftest tests pass in both sets. In the second set, both variants of pv-iopl pass, and so does xsa-296 on two vCPUs.

<details>
<summary>Stock 4.22.0, FRED, pv-ldt-return</summary>

Excerpt of [`logs/stock-test-pv64-pv-ldt-return-fred1/serial.log`](logs/stock-test-pv64-pv-ldt-return-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [00000000136ead45] Using FRED event delivery
[...]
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
<summary>Swapped, FRED, pv-ldt-return</summary>

Excerpt of [`logs/fixed-test-pv64-pv-ldt-return-fred1/serial.log`](logs/fixed-test-pv64-pv-ldt-return-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [00000000136eb322] Using FRED event delivery
[...]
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

Excerpt of [`logs/stock-test-pv64-pv-ldt-return-2vcpu-fred1/serial.log`](logs/stock-test-pv64-pv-ldt-return-2vcpu-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [000000001375dd21] Using FRED event delivery
[...]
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
<summary>Stock 4.22.0, FRED, pv-ldt-return-xdom (console of the receiving guest)</summary>

Excerpt of [`logs/xdom-stock-fred1/serial.log`](logs/xdom-stock-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000041568249] Using FRED event delivery
[...]
XDOM: receiver console after 3s:
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, across domains
  50000 returns, 50000 faults: cr2 0: 49728, cr2 = other domain's marker 0x1dead0000000: 272, other: 0 (last 0000000000000000)
Fail: got another domain's page-fault address as %cr2
Test result: FAILURE
```
</details>

<details>
<summary>Stock 4.22.0, FRED, dom0 test</summary>

Excerpt of [`verification/runs/dom0v2-4.22.0-stock-fred1/serial.log`](verification/runs/dom0v2-4.22.0-stock-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000043e4090c] Using FRED event delivery
[...]
DOM0V: init on 6.18.66-2.qubes.33.fc41.x86_64, Xen 4.22
[...]
DOM0V: started dom0-victim pid=175
dom0-victim: pid=175 demand-faulting fixed=0x2cafe0000000..0x2cafe1000000 aslr=0x7d2624400000..0x7d2625400000
[...]
DOM0V: probe domU created
[...]
DOM0V: probe console after 14s:
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
Independent verifier: PV ERETU #PF stale event-data probe
  250000 returns, 250000 faults: cr2==0: 249988, cr2!=0: 12 (12 distinct)
    leaked[0]: cr2=00007d2624b05000 count=1
    leaked[1]: cr2=ffff888006dff9c8 count=1
    leaked[2]: cr2=ffff888006e46b40 count=1
    leaked[3]: cr2=ffff888005bc4048 count=1
    leaked[4]: cr2=ffff888006dfe5f0 count=1
    leaked[5]: cr2=ffff888005bbfb68 count=1
    leaked[6]: cr2=ffff888006e11980 count=1
    leaked[7]: cr2=ffff888006e11b98 count=1
    leaked[8]: cr2=ffff888006e4dc40 count=1
    leaked[9]: cr2=ffff888006e16ee8 count=1
    leaked[10]: cr2=ffff888006e0e778 count=1
    leaked[11]: cr2=00002cafe09ad000 count=1
Fail: leaked non-zero stale event data across contexts
Test result: FAILURE
```
</details>

<details>
<summary>Swapped, FRED, dom0 test</summary>

Excerpt of [`verification/runs/dom0v2-4.22.0-fixed-fred1/serial.log`](verification/runs/dom0v2-4.22.0-fixed-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000043e42667] Using FRED event delivery
[...]
DOM0V: init on 6.18.66-2.qubes.33.fc41.x86_64, Xen 4.22
[...]
DOM0V: started dom0-victim pid=175
dom0-victim: pid=175 demand-faulting fixed=0x2cafe0000000..0x2cafe1000000 aslr=0x7c90e2800000..0x7c90e3800000
[...]
DOM0V: probe domU created
[...]
DOM0V: probe console after 6s:
[   66.478324] xen-backend console-1-0: xenbus: device forcefully removed from xenstore
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
Independent verifier: PV ERETU #PF stale event-data probe
  250000 returns, 0 faults: cr2==0: 0, cr2!=0: 0 (0 distinct)
Test result: SUCCESS
```
</details>

<details>
<summary>Stock 4.22.0, fred=0, dom0 test</summary>

Excerpt of [`verification/runs/dom0v2-4.22.0-stock-fred0/serial.log`](verification/runs/dom0v2-4.22.0-stock-fred0/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000043e40914] Using IDT event delivery
[...]
DOM0V: init on 6.18.66-2.qubes.33.fc41.x86_64, Xen 4.22
[...]
DOM0V: started dom0-victim pid=175
dom0-victim: pid=175 demand-faulting fixed=0x2cafe0000000..0x2cafe1000000 aslr=0x74fa3e400000..0x74fa3f400000
[...]
DOM0V: probe domU created
[...]
DOM0V: probe console after 8s:
[   69.215691] xen-backend console-1-0: xenbus: device forcefully removed from xenstore
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
Independent verifier: PV ERETU #PF stale event-data probe
  250000 returns, 0 faults: cr2==0: 0, cr2!=0: 0 (0 distinct)
Test result: SUCCESS
```
</details>

<details>
<summary>R4.4 development hypervisor, FRED, dom0 test</summary>

Excerpt of [`verification/runs/dom0v2-4.22.0-r44dev-fred1/serial.log`](verification/runs/dom0v2-4.22.0-r44dev-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000043ec1d77] Using FRED event delivery
[...]
DOM0V: init on 6.18.66-2.qubes.33.fc41.x86_64, Xen 4.22
[...]
DOM0V: started dom0-victim pid=175
dom0-victim: pid=175 demand-faulting fixed=0x2cafe0000000..0x2cafe1000000 aslr=0x7af3d6000000..0x7af3d7000000
[...]
DOM0V: probe domU created
[...]
DOM0V: probe console after 14s:
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
Independent verifier: PV ERETU #PF stale event-data probe
  250000 returns, 250000 faults: cr2==0: 249936, cr2!=0: 64 (32 distinct)
    leaked[0]: cr2=ffff888005b7e510 count=1
    leaked[1]: cr2=00007af3d6bc6000 count=1
    leaked[2]: cr2=ffff888005b898a0 count=1
    leaked[3]: cr2=ffff888006e0d4d0 count=1
    leaked[4]: cr2=ffff888006e23fa8 count=1
    leaked[5]: cr2=ffff888006e0a480 count=1
    leaked[6]: cr2=ffff888006e0a9a8 count=1
    leaked[7]: cr2=00002cafe0098000 count=1
    leaked[8]: cr2=00002cafe0383000 count=1
    leaked[9]: cr2=00002cafe08df000 count=1
    leaked[10]: cr2=ffff888006dce250 count=1
    leaked[11]: cr2=ffff888006dcef88 count=1
    leaked[12]: cr2=ffff888006dd2450 count=1
    leaked[13]: cr2=ffff888006dd3188 count=1
    leaked[14]: cr2=ffff888006dd3488 count=1
    leaked[15]: cr2=ffff888006dd3688 count=1
    leaked[16]: cr2=ffff888005b6eb78 count=1
    leaked[17]: cr2=ffff888006dd4ab0 count=1
    leaked[18]: cr2=ffff888006e0d8a0 count=1
    leaked[19]: cr2=00002cafe09dd000 count=1
    leaked[20]: cr2=ffff888006dd0d88 count=1
    leaked[21]: cr2=ffff888005b8db28 count=1
    leaked[22]: cr2=ffff888006e129b8 count=1
    leaked[23]: cr2=ffff888006e13050 count=1
    leaked[24]: cr2=ffff8880056bf4f8 count=1
    leaked[25]: cr2=00007af3d65c6000 count=1
    leaked[26]: cr2=ffff88800565b020 count=1
    leaked[27]: cr2=ffff888005b88f98 count=1
    leaked[28]: cr2=ffff888006dd6f00 count=1
    leaked[29]: cr2=ffff888005b725c8 count=1
    leaked[30]: cr2=ffff888005b72cf0 count=1
    leaked[31]: cr2=ffff8880059238f8 count=1
Fail: leaked non-zero stale event data across contexts
Test result: FAILURE
```
</details>

Each run folder holds the full serial log, the Bochs configuration and the metadata of the run: image hashes, Xen command line, and start and end times for runs that finished. Runs of the first set are in [`logs/`](logs/), runs of the second set in [`verification/runs/`](verification/runs/). In the folder names, `fixed` is the swapped build and `reverted` the build swapped back. `r44dev` is the R4.4 development hypervisor, and `dom0v2-*` are the dom0 test. [`verification/matrix.log`](verification/matrix.log) and [`verification/dom0v2.log`](verification/dom0v2.log) sum up the second set.

The dom0 init and guest configuration in [`verification/dom0/`](verification/dom0/) come from the record of the second set. They are the versions written before the image of its `dom0v2-*` runs was built, and the published-steps run below used them unchanged. [`verification/build/SHA256SUMS`](verification/build/SHA256SUMS) lists the images of the second set, but it predates the rebuild of the dom0 image for the `dom0v2-*` runs. Each `meta.txt` of those runs records the hash of the rebuilt dom0 image, which contains the rebuilt probe.

Seven runs of the second set are left out of the results. The five `dom0v-4.22.0-*` runs used a first version of the dom0 program. Its signal handling made system calls that rewrote the slot, so these runs show no dom0 addresses. In the two `*-staging-stock-fred1` runs of the two-guest and dom0 tests, the Xen 4.22 tools couldn't set up dom0 on the 4.23 development hypervisor (`Permission denied` from libxl), so they have no result. `dom0v-staging-stock-fred1` also has no end time and is missing from the summary files.

In the metadata, configurations and scripts, lab host names, boot IDs and working-directory paths were replaced. In the serial logs and scripts, two run labels that named internal work items were renamed to `XDOM` and `DOM0V`. Nothing else was changed.

## Reproduce

You need git, gcc, g++, make, xorriso, and grub-mkrescue from GRUB with the BIOS modules (`grub-pc-bin`). The two-guest and dom0 tests also need cpio and a static busybox. Run everything from this directory, which the scripts use as their work directory.

1. Clone Bochs into `Bochs/` and check out commit 1a795b1c94c3. Then `sh scripts/bochs-build.sh` builds it into `inst/`, reusing that checkout.
2. Run `mkdir -p arms xtf xdom`. Build Xen 4.22.0 from RELEASE-4.22.0 with any configuration that has `CONFIG_PV=y`. The first set started from the R4.4 package configuration in qubes-vmm-xen and ran olddefconfig. [`build/xen-4.22.0.config`](build/xen-4.22.0.config) is the configuration of the R4.4 hypervisor package, and the second set used [`verification/build/xen.config`](verification/build/xen.config). Copy `xen/xen.gz` to `arms/xen-4.22.0-stock.gz`. Then exchange the two sides of the assignment on line 2578 of `xen/arch/x86/traps.c`, build again and copy the image to `arms/xen-4.22.0-fixed.gz`. Undo the change, build once more and copy the image to `arms/xen-4.22.0-reverted.gz`.
3. Copy the test directories in `tests/`, except the dom0 program, into the tests directory of an XTF checkout (tested at 453490df6f65), and run make in the checkout. Each test binary lands in the directory of its test, for example `tests/pv-ldt-return/test-pv64-pv-ldt-return`. Copy the binaries of the one- and two-vCPU tests to `xtf/`.
4. Run the one- and two-vCPU tests. Each run took under a minute here.

```sh
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return 1 600
sh scripts/bochs-run.sh fixed test-pv64-pv-ldt-return 1 600
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return-2vcpu 1 600 2
sh scripts/bochs-run.sh fixed test-pv64-pv-ldt-return-2vcpu 1 600 2
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return-2vcpu 0 600 2
```

The script boots Xen with `fred=<0|1>` and the test as dom0 from a GRUB image, waits for `Test result:` on the serial port and prints the result lines. `scripts/bochs-batch.sh` and `scripts/bochs-batch-2vcpu.sh` run all the arms.

5. For the two-guest test, run `sh scripts/collect-dom0-bundle.sh` as root in a dom0 with Xen 4.22 tools (here the Qubes OS R4.4 development build). Copy the resulting `/root/xdom-bundle.tgz` into this directory and unpack it there. Then `sh scripts/mk-xdom-initramfs.sh xdom-bundle <XTF checkout>/tests` writes the dom0 kernel and the initramfs into `xdom/`. Each run took under two minutes here.

```sh
sh scripts/bochs-xdom-run.sh stock 1 2400
sh scripts/bochs-xdom-run.sh fixed 1 2400
sh scripts/bochs-xdom-run.sh stock 0 2400
```

6. For the dom0 test, build a second initramfs from the unpacked one that step 5 leaves in `xdom/initramfs/`.

```sh
cp -a xdom/initramfs xdom/dom0v
cp verification/dom0/init xdom/dom0v/init
rm -f xdom/dom0v/etc/xen/spin.cfg xdom/dom0v/etc/xen/recv.cfg xdom/dom0v/tests/*
cp verification/dom0/probe.cfg xdom/dom0v/etc/xen/probe.cfg
gcc -O2 -static -Wall -Wextra -o xdom/dom0v/bin/dom0-victim tests/dom0-victim/dom0_victim.c
cp <XTF checkout>/tests/pv-fred-leak-probe/test-pv64-pv-fred-leak-probe xdom/dom0v/tests/
(cd xdom/dom0v && find . | cpio -o -H newc --quiet | gzip -9) > xdom/dom0v-initramfs.cpio.gz
cp xdom/vmlinuz xdom/vmlinuz-r44
```

Set `D` on line 3 of `verification/scripts/bochs_run_multidom.sh` to this directory, then run the arms. Each run took under two minutes here.

```sh
sh verification/scripts/bochs_run_multidom.sh dom0v2 4.22.0-stock 1 900 dom0v-initramfs.cpio.gz DOM0V-END
sh verification/scripts/bochs_run_multidom.sh dom0v2 4.22.0-fixed 1 900 dom0v-initramfs.cpio.gz DOM0V-END
sh verification/scripts/bochs_run_multidom.sh dom0v2 4.22.0-stock 0 900 dom0v-initramfs.cpio.gz DOM0V-END
```

The two-guest steps were run once as written, with an initramfs rebuilt by these scripts. Stock with FRED gave 500 of 50,000 returns with the marker of the other guest ([`logs/xdom-stock-fred1-published-steps/`](logs/xdom-stock-fred1-published-steps/)). The dom0 steps were also run once as written, from a fresh copy of this folder. That run built Bochs in step 1 and the probe in step 3, and it took the Xen images and the two-guest initramfs of the first set. Stock with FRED gave 9 dom0 addresses in 250,000 returns: 5 kernel addresses, 2 in the randomized mapping and 2 in the fixed one. The swapped build and `fred=0` gave no faults ([`verification/runs-published-steps/`](verification/runs-published-steps/)).

The counts vary with timing. In the two-guest test, a return that carries the marker of the other guest shows the leak. In the dom0 test, a value inside the mappings that `dom0-victim` prints, or in the dom0 kernel range, shows it. The hashes of the Xen images and the other inputs are in `build/` and `verification/build/SHA256SUMS`.

## Check a fix

Build the candidate as another arm, for example `arms/xen-4.22.0-candidate.gz`, and run the commands above with that arm name. With FRED, a fixed Xen passes the one-vCPU test with `%cr2` 0x110000 in phase 1. It passes the two-vCPU, two-guest and dom0 tests with 0 faults, and the XTF example, selftest, pv-iopl and xsa-296 tests still pass. In both sets, the swapped build passed the one-vCPU, two-vCPU and two-guest tests and the example and selftest tests. The dom0, pv-iopl and xsa-296 tests ran on it only in the second set, and the dom0 test again in the published-steps run. The two-guest and dom0 tests create their guests with xl, so they should also run on a machine with FRED (not tried).

## Files

| Path | What it is |
|---|---|
| [`tests/`](tests/) | XTF tests and the dom0 program |
| [`scripts/`](scripts/) | Bochs build and run scripts, and the dom0 bundle and initramfs scripts of the first set |
| [`logs/`](logs/) | runs of the first set |
| [`verification/`](verification/) | run scripts, dom0 init and guest configuration, build hashes and runs of the second set, and in `runs-published-steps/` the run of the published dom0 steps |
| [`build/`](build/) | Xen configuration and image hashes of the first set |

Models used: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, this page by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
