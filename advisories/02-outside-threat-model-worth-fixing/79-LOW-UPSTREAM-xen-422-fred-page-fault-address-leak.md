# Xen 4.22 with FRED: a PV guest can receive page-fault addresses of dom0 and other PV domains

On a CPU with FRED, Xen 4.22 can give a 64-bit PV guest the page-fault address of another PV domain on the same CPU, dom0 included. The Qubes OS R4.4 development build runs dom0 and stub domains in PV mode. So an attacker who controls the kernel of a PV qube or of a stub domain could learn page-fault addresses of dom0. Only an emulator demonstrated this because no test CPU has FRED.

The attacker needs the kernel of an unprivileged 64-bit PV guest with one vCPU, its own LDT and the iret hypercall, and no privileges in Xen. The boundary is Xen's isolation between domains. The precondition is Xen 4.22.0, 4.22.1, `stable-4.22` or staging with FRED in use, or Xen 4.21.1 to 4.21.3 with `fred=1`, and the attacker and the victim on the same physical CPU. Xen uses FRED by default on AMD CPUs that have it, and on Intel only with `fred=1`. In the emulator, an unprivileged PV guest received 12 page-fault addresses of dom0 in 250,000 returns. Ten were dom0 kernel addresses, one was in a randomized mapping of a dom0 process, and one was in a mapping at a fixed address.

Kind and priority: `sec:low`, below this repository's QSB bar. No released Qubes OS version is affected, CPUs with FRED are recent, and the evidence comes from an emulator.

## Impact

Xen leaks event data (the fault address for page faults), never memory contents. Xen can reflect a page fault on the return to a PV guest. It then hands the guest the event data of the last entry into Xen from ring 3 on that CPU, instead of the address of this fault. A 64-bit PV kernel runs in ring 3 too. Usually that entry is the guest's own system call for the iret hypercall. It belongs to another domain when the guest's vCPU was descheduled between that call and the return, and another PV vCPU took a page fault in ring 3 meanwhile. Which addresses arrive depends on timing.

Page-fault addresses reveal where dom0 stores kernel data and maps process memory, including randomized mappings. On their own they give no access to dom0. They can help another attack bypass dom0's randomized memory layout.

HVM and PVH qubes take part on neither side, because they enter Xen through VM exits, which don't write the data involved. The device model of an HVM qube runs as a user-space process in its stub domain. Only a PV guest kernel triggered the leak in tests. User space wasn't tested.

The same bug causes a page fault when a PV guest returns to a valid LDT code segment whose page Xen hasn't mapped yet.

## Am I affected?

Qubes OS R4.3 isn't affected: it ships Xen 4.19.6, which has no FRED code. On an R4.4 development system, run this in dom0:

```sh
sudo xl info | grep xen_version
sudo xl dmesg | grep 'event delivery'
```

If the version is 4.22 and the second command prints `Using FRED event delivery`, Xen takes the affected path. `Using IDT event delivery` means it doesn't. No output is inconclusive: the boot messages may have left the buffer. [Xen's documentation](https://github.com/xen-project/xen/blob/0de4c39a865c09a6d3abaefcd7424434cd238065/docs/misc/xen-command-line.pandoc#L1259-L1268) names the CPUs that have FRED: AMD Zen 6, and Intel Panther Lake and Diamond Rapids. Xen 4.21.1 to 4.21.3 have the same code but use FRED only with `fred=1`.

## Workaround

Add `fred=0` to the Xen command line, in dom0, as [the workarounds page](../WORKAROUNDS.md#15-optional-cpu-side-channel-hardening-boot-options) describes for other Xen options:

```sh
sudo nano /etc/default/grub    # or any editor: append fred=0 inside GRUB_CMDLINE_XEN_DEFAULT="..."
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
sudo reboot
```

Xen then uses IDT event delivery, which takes the fault address from the CPU's `%cr2` register. In the emulator, stock Xen 4.22.0 with `fred=0` passed all four tests. The option wasn't tried on an installed Qubes system.

## Verify

After rebooting, run in dom0:

```sh
sudo xl dmesg | grep 'event delivery'     # should print: Using IDT event delivery
sudo xl info | grep xen_commandline       # should contain: fred=0
```

## Fix state

No upstream fix exists as of 15 December 2026. The faulty line was still in staging at 63ff34b475b8, in `stable-4.22` at 59e7e3917930 and in `stable-4.21` at 5304bfb1577b. It is in `handle_eretu_event()` in `xen/arch/x86/traps.c`, which copies the event data in the wrong direction. A fix has to copy it from the fault frame to the guest frame, the way the four assignments after it copy the other fields.

The bug report went to the Xen security team on 17 December 2026, and the team hadn't replied by 21 December. It describes the fix in words and carries no patch, because the Xen project accepts only patches with a sign-off by a real person ([xen-devel, 15 December](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html)). On 21 December the audit reported it to Qubes OS as [QubesOS/qubes-issues#11431](https://github.com/QubesOS/qubes-issues/issues/11431) (`sec:low`).

## What was not shown

- A real CPU with FRED. The emulator, Bochs, calls its FRED support experimental.
- AMD. The emulated CPU is an Intel model, run with `fred=1`. By reading the code, AMD takes the same path.
- An installed Qubes OS R4.4 system with FRED. The emulator ran the R4.4 development hypervisor with the R4.4 dom0 kernel and toolstack, not a whole system.
- A trigger from user space in a PV guest, for example from the device model in a stub domain.
- Which other kinds of event data can reach the guest. One run with the R4.4 hypervisor got one value, 0x22f59000, that stays unexplained.

## Evidence

The [proof folder](../../proofs/xen__x86-fred-eretu-event-leak/README.md) has the tests, the scripts and the logs of every run, in two sets. A second model family built Xen and the tests independently for the second set:

| Test | Stock, FRED | Line swapped, FRED | Swapped back, FRED | Stock, `fred=0` |
|---|---|---|---|---|
| one vCPU | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 | FAILURE, `%cr2` 0 | SUCCESS, `%cr2` 0x110000 |
| two vCPUs: returns with the address of vCPU1 | 375 of 20,000 | 0 (no faults) | 375 of 20,000 | 0 (no faults) |
| two guests: returns with the marker of the other guest | 409 of 50,000 | 0 (no faults) | 206 of 50,000 | 0 (no faults) |
| dom0 test: dom0 addresses received | 12 of 250,000 | 0 (no faults) | 14 of 250,000 | 0 (no faults) |

"Line swapped" is a test build with the two sides of the faulty assignment exchanged, and "swapped back" restores it. With FRED, the R4.4 development hypervisor failed all four tests. In its dom0 test the guest got 64 non-zero values in 250,000 returns, and the 32 values that the test recorded were all dom0 addresses.

This excerpt comes from [the serial log](../../proofs/xen__x86-fred-eretu-event-leak/verification/runs/dom0v2-4.22.0-stock-fred1/serial.log) of the dom0 test on stock Xen 4.22.0 with FRED. `[...]` marks left-out lines.

```text
(XEN) [0000000043e4090c] Using FRED event delivery
[...]
dom0-victim: pid=175 demand-faulting fixed=0x2cafe0000000..0x2cafe1000000 aslr=0x7d2624400000..0x7d2625400000
[...]
  250000 returns, 250000 faults: cr2==0: 249988, cr2!=0: 12 (12 distinct)
    leaked[0]: cr2=00007d2624b05000 count=1
    leaked[1]: cr2=ffff888006dff9c8 count=1
[...]
Test result: FAILURE
```

See the [full audit](../../docs/audits/exp-u56-2026-12-15.md).

Models used: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
