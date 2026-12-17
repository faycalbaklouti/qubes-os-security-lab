# Xen with FRED on Intel: a PV guest kernel runs with interrupts off after SYSENTER

When a 64-bit PV guest executes SYSENTER on an Intel host that uses FRED, Xen enters the guest kernel's SYSENTER
handler with hardware interrupts disabled. While the guest kernel runs in that state, Xen gets no timer or other
maskable interrupt on that CPU. A guest kernel that keeps running without entering Xen therefore keeps the CPU. On a
debug build of Xen, the guest's next emulated privileged instruction stops the host at an assertion.

This is a denial of service at most, so it isn't a security issue under the Qubes OS threat model. For Xen it is an
ordinary bug, because FRED on Intel is opt-in (`fred=1`), tech preview and not security supported. The assertion
exists only in debug builds.

## What was shown

The emulator is Bochs `7b1baa792be0` with its `wildcat_lake` model, an Intel CPU with FRED, and one CPU. Xen is staging
`bc0508cfb96d` with the Qubes OS R4.4 config. The XTF test `pv-sysenter-if` runs as a PV dom0. It reads RFLAGS in the
guest kernel after a user-mode #UD, after a user-mode SYSENTER to the registered handler, and after a SYSENTER with no
handler, which Xen turns into a #GP. At each point it then reads the TSC for 300 million cycles and counts jumps of more
than 1,000 cycles between two reads. Such a jump is time the CPU spent in Xen's interrupt handlers.

| Build, event delivery | RFLAGS after SYSENTER | Jumps during the spin after SYSENTER |
|---|---|---|
| staging, `fred=1` | `0x46` (IF clear) | 0 |
| staging with the one-line change below, `fred=1` | `0x246` (IF set) | 599 |
| staging with the change reverted, `fred=1` | `0x46` (IF clear) | 0 |
| staging, `fred=0` | `0x246` (IF set) | 602 |
| 4.22.0, `fred=1` | `0x46` (IF clear) | 0 |

In every run the guest kernel runs with IF set after the #UD, and its spin there sees 599, 602 or 303 jumps (303 on
4.22.0). The SYSENTER that Xen turns into a #GP behaves like the one with a handler.

The second test, `pv-sysenter-cr0`, reads CR0 inside the SYSENTER handler, which Xen emulates for PV guests:

| Build | Result |
|---|---|
| staging debug, `fred=1` | `Assertion 'regs->eflags & X86_EFLAGS_IF' failed at arch/x86/pv/emul-priv-op.c:1371`, then `Panic on CPU 0` |
| staging debug with the change, `fred=1` | SUCCESS |
| staging debug with the change reverted, `fred=1` | the same assertion and panic |
| staging debug, `fred=0` | SUCCESS |
| staging release, `fred=1` | IF clear before the emulated read, set after it |

## Cause

The FRED SYSENTER case in `entry_from_pv()` (staging `xen/arch/x86/traps.c`, line 2432) clears IF in the guest frame, as
the SYSENTER instruction does to RFLAGS:

```
regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);
```

In IDT mode the same IF-clear value reaches the frame, but Xen sets IF again. The SYSENTER entry stub sets it after
saving the flags, and both exits to PV guests set it before SYSRET or IRET. The FRED exit returns the frame unchanged
with ERETU. After that, only the iret hypercall and an emulated privileged instruction set IF again. No other place
clears IF in a PV guest frame. The case came with `76193ef47d91` ("x86/pv: System call handling in FRED mode").

A fix only has to stop clearing IF there, keeping the VM clear:

```
regs->eflags &= ~X86_EFLAGS_VM;
```

The guest-visible IF on its stack frame comes from the event-channel upcall mask, not from this bit, so the guest's
view doesn't change. The runs above used this one-line change as a test-only build.

## Must keep working

With the change, four XTF tests pass under both FRED and IDT: example, selftest, pv-iopl in both of its variations, and
xsa-339, which exercises SYSENTER with NT set. The pv-iopl and xsa-339 tests also pass on the debug build with FRED.
The same tests pass on the unchanged build.

## Who can hit it

| Version | When |
|---|---|
| staging, stable-4.22, 4.22.0, 4.22.1 | Intel CPUs with FRED and `fred=1` |
| stable-4.21, 4.21.1 to 4.21.3 | the same, with `fred=1` |
| any version on AMD | never: SYSENTER raises #UD in 64-bit mode on AMD CPUs |

Qubes OS R4.4, still in development, builds Xen 4.22.0 and runs dom0 and the stub domains in PV mode, but it doesn't set
`fred=1`. Qubes OS R4.3 ships Xen 4.19.6, which has no FRED code.

A benign Linux PV guest can take this path too. 64-bit Linux PV kernels register a SYSENTER handler for 32-bit
processes on Intel CPUs (`xen_enable_sysenter()` in `arch/x86/xen/setup.c`, checked in Linux 6.18). Such a process would
then run each SYSENTER system call in the kernel with interrupts off, until the kernel returns to it. I didn't run a
Linux guest.

The workaround is not to boot Intel hosts with `fred=1`, which is also the default.

## How to reproduce

1. Put these checkouts side by side in one work directory, with this folder's `scripts/` beside them:

   | Directory | Repository | Commit |
   |---|---|---|
   | `xen` | xen.git | `bc0508cfb96d` (and `RELEASE-4.22.0`) |
   | `qvx` | QubesOS/qubes-vmm-xen | `9b0525df4bcc` |
   | `xtf` | xtf.git, with the two tests from this folder's `tests/` added | `453490df6f65` |
   | `bochs-src` | Bochs | `7b1baa792be0` |

2. Run `sh scripts/build-all.sh`. It builds Bochs, XTF and the Xen images: stock, with the test-only change, and with
   the change reverted by `git revert`, each as a release and a debug build.
3. Run `sh scripts/run-matrix.sh`. The runs for this page are the `sysenter-*` and `regression-*` lines of its matrix.
4. Run `python3 scripts/summarize-runs.py runs summary.txt` to collect the decisive lines of every run.

## Not tested

- Real FRED hardware.
- More than one CPU. Other CPUs waiting on this one, for example for a TLB flush, would stall too. That is expected from
  the code, not shown.
- A Linux PV guest with 32-bit processes.

## The build and emulation host

Ubuntu 24.04 with gcc 13.3.0 and GRUB 2.12. KSM was on on that host. It doesn't affect the timing measured here: the
emulator's clock follows the instruction count, so the TSC jumps count emulated time, not time on the host.

Models used: the finding by Gemini 4 Neon, and the verification, the tests, the test-only change, the scripts and this page by Claude Opus 5.5.

Written with AI assistance: Gemini 4 Neon found this, Claude Opus 5.5 verified it, wrote the tests and this page, and no person checked the results by hand.
