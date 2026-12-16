# Xen 4.22 with FRED: a PV guest can receive other domains' page-fault addresses

Xen can give a 64-bit PV guest a stale page-fault address when FRED is in use and the return to that guest takes a page fault. With control of the kernel of an unprivileged PV guest, an attacker can use this to receive page-fault addresses of other PV domains on the same CPU. These include kernel and user-space addresses of dom0. The tests ran in an emulator, and no real FRED hardware was tested.

**Security grounds.** The attacking PV guest needs one vCPU, its own LDT and the iret hypercall, and no privileges in Xen. When Xen reflects a page fault on the return to the guest, it gives the guest stale event data as the fault address. The data comes from an earlier ring-3 entry into Xen by a PV vCPU on that physical CPU, and 64-bit PV kernels run in ring 3 too. That entry usually belongs to the guest itself. When another PV vCPU entered Xen from ring 3 on that CPU more recently, for example while the guest was descheduled, the guest can get the event data of that vCPU instead.

In Xen 4.22, FRED is on by default on AMD CPUs that have it (Zen 6), and the [Xen documentation](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/docs/misc/xen-command-line.pandoc#L1259-L1268) calls it fully supported there. On Intel it is opt-in with `fred=1` and documented as tech preview, not security supported. In 4.21 it is off by default. The runs used an emulated Intel CPU with `fred=1`. Reading the code suggests the same path on AMD, but AMD wasn't tested. In the emulator, an unprivileged PV guest received 12 page-fault addresses of dom0 in 250,000 returns. Among them were dom0 kernel addresses and an address in a randomized mapping of a dom0 process. The cause is one assignment that copies the event data in the wrong direction. With that assignment reversed in a test-only build, or with `fred=0`, the guest received none.

**Qubes OS.** Qubes OS R4.4, still in development, runs Xen 4.22 with dom0 and the stub domains in PV mode. Its qubes run in PVH or HVM mode unless a user switches one to PV. With control of the kernel of a PV qube or of a stub domain, an attacker could receive page-fault addresses of dom0 this way when Xen uses FRED. An HVM qube can't trigger the path directly. Its device model runs as a user-space process in the stub domain. The tests triggered the path only from a PV guest kernel. They didn't check whether user space in a PV guest, such as that device model, can reach it through LDT support in the guest kernel. The emulator showed the leak with the R4.4 development hypervisor, with the R4.4 dom0 kernel as the victim. The tests did not cover an installed Qubes OS system with FRED hardware. Qubes OS R4.3 runs Xen 4.19.6, which doesn't have this code.

| Scope | Details |
|---|---|
| Affected code | `handle_eretu_event()` in `xen/arch/x86/traps.c`, added by 99edc6c2a0f5 ("x86/pv: ERETU error handling"). Line 2578 in 4.22.0, 4.22.1 and stable-4.22 at 59e7e3917930. Line 2552 in staging, read at 63ff34b475b8 and run at 3ddf525d3708, which has the same function. Line 2576 in 4.21.1 to 4.21.3 and stable-4.21 at 5304bfb1577b, through the backport 6ad825078ee9 |
| Run on | Bochs with FRED emulation (Intel `wildcat_lake` model, `fred=1`, and `fred=0` as the control): Xen 4.22.0 and staging built from source, and the hypervisor of the Qubes OS R4.4 development package `xen-hypervisor-4.22.0-1.18` |
| Not run | real FRED hardware, FRED on AMD (emulated or real), an installed Qubes OS system with FRED. 4.22.1 and the 4.21 releases were checked by reading the code only |

## Am I affected?

Run in dom0:

```sh
sudo xl dmesg | grep 'event delivery'
```

If your Xen is one of the affected versions in the table and prints `Using FRED event delivery`, it takes the affected path whenever a return to a PV domain faults. `Using IDT event delivery` means it doesn't. No output is inconclusive: Xen may be older than 4.21, such as 4.19 in Qubes OS R4.3, or the boot message may have left the buffer. In that case `sudo xl info | grep xen_version` shows the version. Only PV domains take part, on either side: a PV dom0, PV stub domains and PV guests. HVM and PVH domains exit to Xen through VM exits and never write the per-CPU slot involved.

## Workaround

Add `fred=0` to the Xen command line and reboot. Xen then uses IDT delivery, which takes the fault address from `%cr2`. After rebooting, repeat the `xl dmesg` check. It should print `Using IDT event delivery`. With `fred=0`, stock Xen passed all four tests in the results table below on the emulated CPU.

## What goes wrong

`handle_eretu_event()` runs when the ERETU instruction faults on the way back to a PV guest, for example because the code segment of the guest is in an LDT page that Xen hasn't mapped yet. In that function, `regs` is the fault frame, the frame of the fault that Xen took on the ERETU. `gregs` is the guest frame that the ERETU was returning to. The function rewrites the guest frame and hands the fault on as if the guest had taken it. The handler for guest faults then either maps the LDT page and retries the return, or reflects the fault to the guest.

The comment before the copy says it copies the exception information from the current frame back onto the interrupted frame. The four assignments after the copy follow that direction, but the event-data line copies the other way ([4.22 source](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/xen/arch/x86/traps.c#L2578-L2582)):

```c
*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);   /* 4.22.0 line 2578 */
gregs->ssx = (regs->ssx & ~0xffff) | gregs->ss;
gregs->csx = (regs->csx & ~0xffff) | gregs->cs;
gregs->error_code   = regs->error_code;
gregs->entry_vector = regs->entry_vector;
```

The event data of the guest frame lives in the per-CPU `struct cpu_info`, and FRED writes it on ring-3 entries of PV vCPUs into Xen. `entry_from_pv()` reads that slot and passes it to `handle_PF()` as the fault address. A context switch saves and restores only the register frame, not this slot. So after a context switch the slot can still hold event data that another PV vCPU left there when it entered Xen from ring 3 on this CPU.

For a page fault, event data is the fault address. Other events carry other values, for example the pending debug bits of a debug exception, as the [comment on the event-data structure](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/xen/arch/x86/include/asm/cpu-user-regs.h#L103-L113) lists. The leaked values the tests identified were page-fault addresses. One value in an R4.4 run, 0x22f59000, stays unexplained, and the tests didn't check whether other kinds of event data can reach that slot.

A fix has to copy the event data from the fault frame to the guest frame, like the four assignments after it. In the code, `entry_from_pv()` is reached only through `entry_FRED_R3`: after an event from ring 3, for which the CPU writes the event data itself, or after this redirect. The IDT path reads `%cr2` and isn't affected.

The same bug breaks PV guests that run code from LDT segments. Such a guest gets a page fault when it returns to an LDT code segment whose page Xen hasn't mapped yet, even with a valid LDT. The second phase of the one-vCPU test shows this. Xen sees the wrong address, so it can't map the LDT page and retry.

## How it was shown

All tests ran in Bochs, which emulates FRED with its `wildcat_lake` CPU model, here with one CPU (commit [1a795b1c94c3](https://github.com/bochs-emu/Bochs/commit/1a795b1c94c38f9a3404b539eacf23264bf4d2f4)). With `fred=1`, Xen printed `Using FRED event delivery`. With `fred=0`, it printed `Using IDT event delivery`. There are two separate sets of runs. Each built Xen 4.22.0 three times from one tree: stock, with the two sides of that one assignment exchanged (a test-only change, called "swapped" below), and swapped back. The second set used fresh builds of Xen and the XTF tests, but reused the dom0 kernel and tools of the first. The second set also included a staging build and the dom0 test. The emulation host had KSM on.

The tests are [XTF](https://xenbits.xen.org/gitweb/?p=xtf.git) tests, and the dom0 test adds a small Linux program for dom0 (sources in [`tests/`](tests/)):

- The one-vCPU test, `pv-ldt-return`, loads its LDT with `MMUEXT_SET_LDT` and returns to a user code segment in it before Xen has mapped the LDT page. With a writable LDT page Xen must reflect a `#PF` at the LDT address (0x110000). With a read-only page the return must succeed with no fault.
- The two-vCPU test, `pv-ldt-return-2vcpu`, makes the same return 20,000 times on vCPU0 with a read-only LDT page. Meanwhile vCPU1, on the same physical CPU, spins on a `#PF` at 0x5ec7e7000000 and never makes a hypercall.
- The two-guest test, `pv-ldt-return-xdom`, makes the same return 50,000 times in one PV guest. Meanwhile `pv-pf-spin` spins on a page fault at 0x1dead0000000 in another PV guest. A Linux dom0 with the Qubes OS R4.4 kernel and Xen 4.22 tools creates both guests with `xl`.
- The dom0 test runs `dom0-victim` in that dom0. `dom0-victim` keeps faulting in two 16 MiB mappings, one at the fixed address 0x2cafe0000000 and one placed by ASLR. The probe `pv-fred-leak-probe` runs in one unprivileged PV guest with one vCPU. It makes the same read-only LDT return 250,000 times, counts every non-zero `%cr2` it gets and records up to 32 distinct values. No other guest runs.

The first two run as dom0, but they use only hypercalls that any PV guest has. They set their own LDT, change their own page mappings, start their own second vCPU and return with the iret hypercall.

| Test | Stock, FRED | Swapped, FRED | Swapped back, FRED | Stock, `fred=0` |
|---|---|---|---|---|
| one-vCPU | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 |
| two-vCPU: returns with the address of vCPU1 | 375 of 20,000 | 0 (no faults) | 375 of 20,000 | 0 (no faults) |
| two-guest: returns with the marker of the other guest | 409 of 50,000 | 0 (no faults) | 206 of 50,000 | 0 (no faults) |
| dom0 test: dom0 addresses received | 12 of 250,000 | 0 (no faults) | 14 of 250,000 | 0 (no faults) |

These are the results of the second set. Of the 12 dom0 addresses on stock, 10 are dom0 kernel addresses (0xffff8880...), one is in the randomized mapping and one in the fixed mapping.

The second set also ran the one- and two-vCPU tests on staging at 3ddf525d3708. Its `handle_eretu_event()` is the same as at 63ff34b475b8, the staging head on 15 December 2026. The staging logs show only the version string 4.23-unstable, and the commit comes from the build record of the second set. On staging the one-vCPU test failed, and 3 of 20,000 two-vCPU returns carried the address of vCPU1.

The R4.4 development hypervisor failed all four tests with FRED. In the two-vCPU test, 1 of 20,000 returns carried the address of vCPU1 in each set. In the two-guest test, 79 of 50,000 returns carried the marker of the other guest in the first set, and 77 in the second. The second set also saw one other non-zero value, 0x22f59000. In the dom0 test, 64 of 250,000 returns carried a non-zero value, and the 32 values the test recorded were all dom0 addresses. With `fred=0`, the R4.4 development hypervisor passed the one-vCPU and two-vCPU tests, the two run in that configuration.

The first set ran the first three tests with the same outcomes as the second. It got 375 of 20,000 in the two-vCPU test, and 272 and 430 of 50,000 in the two-guest test on stock and on the build swapped back.

The fault address the guest receives is usually 0, the event data of the SYSCALL that the guest makes for the iret hypercall. The fault address belongs to another domain when the returning vCPU is descheduled between that hypercall and the ERETU, and another PV vCPU takes a page fault from ring 3 meanwhile. So the counts depend on timing. Bochs calls its FRED emulation experimental. But the only source change between the three Xen 4.22.0 builds is that assignment, and changing it decided whether the tests passed in Bochs.

On the swapped build with FRED, the XTF `example` and `selftest` tests passed in both sets. In the second set, both variants of `pv-iopl` passed, and so did `xsa-296` on two vCPUs.

<details>
<summary>Stock 4.22.0, FRED, one-vCPU test</summary>

Excerpt of [`verification/runs/4.22.0-stock-test-pv64-pv-ldt-return-fred1/serial.log`](verification/runs/4.22.0-stock-test-pv64-pv-ldt-return-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [00000000137006ee] Using FRED event delivery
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
<summary>Swapped, FRED, one-vCPU test</summary>

Excerpt of [`verification/runs/4.22.0-fixed-test-pv64-pv-ldt-return-fred1/serial.log`](verification/runs/4.22.0-fixed-test-pv64-pv-ldt-return-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000013702a21] Using FRED event delivery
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
<summary>Stock 4.22.0, FRED, two-vCPU test</summary>

Excerpt of [`verification/runs/4.22.0-stock-test-pv64-pv-ldt-return-2vcpu-fred1/serial.log`](verification/runs/4.22.0-stock-test-pv64-pv-ldt-return-2vcpu-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [000000001373bc29] Using FRED event delivery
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
<summary>Stock 4.22.0, FRED, two-guest test (console of the receiving guest)</summary>

Excerpt of [`verification/runs/xdom-4.22.0-stock-fred1/serial.log`](verification/runs/xdom-4.22.0-stock-fred1/serial.log); `[...]` marks left-out lines.

```text
(XEN) [0000000041568239] Using FRED event delivery
[...]
XDOM: receiver console after 3s:
--- Xen Test Framework ---
Environment: PV 64bit (Long mode 4 levels)
PV return to an LDT code segment, across domains
  50000 returns, 50000 faults: cr2 0: 49591, cr2 = other domain's marker 0x1dead0000000: 409, other: 0 (last 0000000000000000)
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
<summary>Stock 4.22.0, <code>fred=0</code>, dom0 test</summary>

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

### Run records, image hashes and exclusions

Each run folder holds the full serial log, the Bochs configuration and the metadata of the run: image hashes, Xen command line, and start and end times for runs that finished. Runs of the first set are in [`logs/`](logs/), runs of the second set in [`verification/runs/`](verification/runs/). In the folder names, `fixed` is the swapped build and `reverted` the build swapped back. `r44dev` is the R4.4 development hypervisor, and `dom0v2-*` are the dom0 test. [`verification/matrix.log`](verification/matrix.log) and [`verification/dom0v2.log`](verification/dom0v2.log) sum up the second set.

[`verification/dom0/`](verification/dom0/) holds the dom0 init and the guest configuration from the record of the second set. They are the last versions written there before the image of its `dom0v2-*` runs was built. The dom0 rerun below used them unchanged. [`verification/build/SHA256SUMS`](verification/build/SHA256SUMS) lists the images of the second set, but it predates the rebuild of the dom0 image for the `dom0v2-*` runs. Each `meta.txt` of those runs records the hash of the rebuilt dom0 image, which contains the rebuilt probe.

The results exclude seven runs from the second set. The five `dom0v-4.22.0-*` runs used a first version of the dom0 program and an earlier probe with 40,000 returns. The signal handling of that dom0 program made system calls that rewrote the slot, so these runs show no dom0 addresses. In the two `*-staging-stock-fred1` runs of the two-guest and dom0 tests, the Xen 4.22 tools couldn't set up dom0 on the 4.23 development hypervisor (`Permission denied` from libxl). So those two runs have no result. `dom0v-staging-stock-fred1` also has no end time and is missing from the summary files.

Some names were replaced in the metadata, configurations and scripts: lab host names, boot IDs and working-directory paths. In the serial logs and scripts, the run labels `XDOM` and `DOM0V` replace two labels that named internal work items. Nothing else was changed.

## Reproduce

You need git, gcc, g++, make, xorriso, and grub-mkrescue from GRUB with the BIOS modules (`grub-pc-bin`). The two-guest and dom0 tests also need cpio and a static busybox. Run everything from this directory. The scripts in `scripts/` use it as their work directory, and the dom0 script needs it on its line 3 (step 6). Below, `$XTF` stands for an XTF checkout.

1. Clone Bochs into `Bochs/` and check out commit 1a795b1c94c3. Then `sh scripts/bochs-build.sh` builds it into `inst/`, reusing that checkout.
2. Run `mkdir -p arms xtf xdom`. Build Xen 4.22.0 from RELEASE-4.22.0 with any configuration that has `CONFIG_PV=y`. The first set started from the R4.4 package configuration in qubes-vmm-xen and ran olddefconfig. [`build/xen-4.22.0.config`](build/xen-4.22.0.config) is the configuration of the R4.4 hypervisor package, and the second set used [`verification/build/xen.config`](verification/build/xen.config). Copy `xen/xen.gz` to `arms/xen-4.22.0-stock.gz`. Then exchange the two sides of the assignment on line 2578 of `xen/arch/x86/traps.c`, build again and copy the image to `arms/xen-4.22.0-fixed.gz`. Undo the change, build once more and copy the image to `arms/xen-4.22.0-reverted.gz`.
3. Copy the test directories in `tests/` into `$XTF/tests/`. Leave out `tests/dom0-victim`, which step 6 builds for dom0. Then run `make` in `$XTF`. Each test binary lands in the directory of its test, for example `$XTF/tests/pv-ldt-return/test-pv64-pv-ldt-return`. Copy the binaries of the one- and two-vCPU tests to `xtf/`.
4. Run the one- and two-vCPU tests. Each run took under a minute here.

```sh
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return 1 600
sh scripts/bochs-run.sh fixed test-pv64-pv-ldt-return 1 600
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return-2vcpu 1 600 2
sh scripts/bochs-run.sh fixed test-pv64-pv-ldt-return-2vcpu 1 600 2
sh scripts/bochs-run.sh stock test-pv64-pv-ldt-return-2vcpu 0 600 2
```

The script boots Xen with `fred=<0|1>` and the test as dom0 from a GRUB image, waits for `Test result:` on the serial port and prints the result lines. `scripts/bochs-batch.sh` and `scripts/bochs-batch-2vcpu.sh` run all the configurations. The other XTF tests in the results run the same way, and `verification/scripts/run_all_matrix.sh` lists their arguments.

5. For the two-guest test, run `sh scripts/collect-dom0-bundle.sh` as root in a dom0 with Xen 4.22 tools (here the Qubes OS R4.4 development build). Copy the resulting `/root/xdom-bundle.tgz` into this directory and unpack it there. Then `sh scripts/mk-xdom-initramfs.sh xdom-bundle $XTF/tests` writes the dom0 kernel and the initramfs into `xdom/`. Each run took under two minutes here.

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
cp $XTF/tests/pv-fred-leak-probe/test-pv64-pv-fred-leak-probe xdom/dom0v/tests/
(cd xdom/dom0v && find . | cpio -o -H newc --quiet | gzip -9) > xdom/dom0v-initramfs.cpio.gz
cp xdom/vmlinuz xdom/vmlinuz-r44
```

Set `D` on line 3 of `verification/scripts/bochs_run_multidom.sh` to this directory, then run the three configurations. Each run took under two minutes here.

```sh
sh verification/scripts/bochs_run_multidom.sh dom0v2 4.22.0-stock 1 900 dom0v-initramfs.cpio.gz DOM0V-END
sh verification/scripts/bochs_run_multidom.sh dom0v2 4.22.0-fixed 1 900 dom0v-initramfs.cpio.gz DOM0V-END
sh verification/scripts/bochs_run_multidom.sh dom0v2 4.22.0-stock 0 900 dom0v-initramfs.cpio.gz DOM0V-END
```

The two-guest steps were run once as written, with an initramfs rebuilt by these scripts. Stock with FRED gave 500 of 50,000 returns with the marker of the other guest ([`logs/xdom-stock-fred1-published-steps/`](logs/xdom-stock-fred1-published-steps/)). The dom0 rerun started from a fresh copy of this folder and reused the Xen images and the two-guest initramfs of the first set. It built Bochs in step 1 and the probe in step 3, and it ran step 6 as written. Stock with FRED gave 9 dom0 addresses in 250,000 returns: 5 kernel addresses, 2 in the randomized mapping and 2 in the fixed one. The swapped build and `fred=0` gave no faults ([`verification/runs-published-steps/`](verification/runs-published-steps/)).

The counts vary with timing. In the two-guest test, the leak shows as a return with the marker of the other guest. In the dom0 test, it shows as a value inside the mappings that `dom0-victim` prints, or in the dom0 kernel range.

## Check a fix

Build the candidate as another Xen image, for example `arms/xen-4.22.0-candidate.gz`. Then run the commands above with `candidate` in place of `stock` in steps 4 and 5. In step 6, use `4.22.0-candidate` instead. With FRED, a fixed Xen passes the one-vCPU test with `%cr2` 0x110000 in phase 1. It passes the two-vCPU, two-guest and dom0 tests with 0 faults. The XTF `example` and `selftest` tests still pass. So do `pv-iopl` and `xsa-296`. The swapped build met these criteria in the runs described above.

## Files

| Path | What it is |
|---|---|
| [`tests/`](tests/) | XTF tests and the dom0 program |
| [`scripts/`](scripts/) | Bochs build and run scripts, and the dom0 bundle and initramfs scripts of the first set |
| [`logs/`](logs/) | runs of the first set, and in `xdom-stock-fred1-published-steps/` the run of the published two-guest steps |
| [`verification/`](verification/) | run scripts, dom0 init and guest configuration, build hashes and runs of the second set, and in `runs-published-steps/` the dom0 rerun |
| [`build/`](build/) | Xen configuration and image hashes of the first set |

Models used: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, this page by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
