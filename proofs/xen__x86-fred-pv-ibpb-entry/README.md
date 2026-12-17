# Xen with FRED: `spec-ctrl=ibpb-entry` leaves PV guests without any IBPB

**The Xen security team answered on 17 December 2026 that this is intended behaviour of the FRED work, not a security issue.** The original description and runs below remain unchanged as the record of the report.

 With
FRED, Xen skips the IBPB on entry from a PV guest. The option, `spec-ctrl=ibpb-entry`, also turns off the IBPB on
context switch. So an attacker who controls an unprivileged PV guest, such as a compromised stub domain, can attempt
branch target injection against the next domain on the same CPU, dom0 included. The emulator runs below showed the
missing IBPBs, not a leak.

**Security grounds.** The attacker's guest runs its own code, so it can train the branch predictors before Xen
switches to the next domain on that CPU. FRED must be in use, as it is by default on AMD CPUs that support it. The Xen
documentation calls FRED fully supported there. The second precondition is `spec-ctrl=ibpb-entry` on the Xen command
line, which the documentation suggests "if it is necessary to protect dom0 too". In an emulator with an Intel CPU
model, I counted no IBPB on entry from the PV guest, and the boot log and the code show IBPB on context switch off. I
haven't shown a leak. From reading the code, I expect the same on AMD, because neither the FRED paths nor the option
handling depend on the vendor. I haven't tested AMD.

 Under FRED, entries from and exits to PV guests run none of the speculation actions Xen
configures for them, while the boot log still lists them. With the default options, whether an AMD host is affected
depends on CPUID bits that I couldn't check on real Zen 6 parts (see Defaults). On Intel, FRED is opt-in and tech
preview. On the emulated Intel CPU, the skip also dropped the MSR_SPEC_CTRL switching that Xen uses for PV guests by
default, and the code skips the VERW too.

## What was shown

Bochs `7b1baa792be0` emulated one Intel CPU with FRED (`wildcat_lake`). It was built
with a small instrumentation that counts WRMSR by MSR index and stamps the running counts onto every COM1 line. Xen is
staging `bc0508cfb96d`, a release build with the Qubes OS R4.4 config. The XTF test `pv-spec-entry-count` runs as a PV
dom0. It makes 1,000 hypercalls, then takes 200 #UD exceptions from user mode, with a console marker before and after
each window.

| MSR writes in the window | IDT (`fred=0`) | FRED (`fred=1`) |
|---|---|---|
| `MSR_PRED_CMD` (IBPB), 1,000 hypercalls, `spec-ctrl=ibpb-entry` | 1,002 | 0 |
| `MSR_PRED_CMD` (IBPB), 200 user #UD, `spec-ctrl=ibpb-entry` | 801 | 0 |
| `MSR_SPEC_CTRL`, 1,000 hypercalls, default options | 2,004 | 0 |
| `MSR_SPEC_CTRL`, 200 user #UD, default options | 1,606 | 0 |

Plain `spec-ctrl=ibpb-entry` covers dom0, so the test domain gets IBPBs under IDT. Xen 4.22.0 with
FRED gave the same zeros. With `spec-ctrl=ibpb-entry`, both modes print the same mitigation lines, without `IBPB-ctxt`:

```text
(XEN)   Xen settings: BTI-Thunk: JMP, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD- BHI_DIS_S+, Other: VERW BRANCH_HARDEN
(XEN)   Support for PV VMs: MSR_SPEC_CTRL VERW IBPB-entry
```

Adding `ibpb` to the option turns IBPB on context switch back on, by the boot log: the settings line then ends in
`Other: IBPB-ctxt VERW BRANCH_HARDEN`. The per-entry counts stay at zero.

See `logs/objdump-fred-paths.txt` for the staging disassembly. The two FRED entry points and the ERETU exit
contain no WRMSR, VERW, LFENCE or CR3 write. The exit path for PV guests starts with a 5-byte NOP, which Xen patches
into a jump to the ERETU exit when FRED is in use.

## Cause

| Code at staging `bc0508cfb96d` | What happens under FRED |
|---|---|
| `entry_FRED_R3`, `x86_64/entry-fred.S` lines 13-33 | spills the registers and calls `entry_from_pv()` without the PV entry actions: IBPB, RSB stuffing, the MSR_SPEC_CTRL write, the BHB sequence and LFENCE |
| `restore_all_guest`, `x86_64/entry.S` line 184 | jumps to the ERETU exit before the guest MSR_SPEC_CTRL load, the XPTI CR3 switch, the PV exit actions and VERW |
| `ibpb_calculations()`, `spec_ctrl.c` lines 1138-1139 | turns IBPB on context switch off when IBPB on entry covers both PV and HVM guests |
| `context_switch()`, `domain.c` line 2277 | issues IBPB only when that flag is set |

Neither `spec_ctrl.c` nor `spec_ctrl_asm.h` checks for FRED. The entry path came with `0e9cc04453fc` ("x86/traps:
Introduce FRED entrypoints"). The exit path came with `87cfcbe9f0b5` ("x86/pv: Guest exception handling in FRED mode").
FRED has been on by default on AMD since `286059a3bbc7` ("x86/fred: Enable FRED by default on AMD systems").

## Defaults

On AMD, Xen uses IBPB on entry from PV guests by default only on CPUs affected by Branch Type Confusion, or by SRSO
across the user/supervisor boundary. Upstream's comment on the entry macro says this "is not needed on Zen5 and later
parts when SRSO_U/S_NO is enumerated". Xen turns RSB stuffing for PV guests off when it has SMEP, a full-width RSB and no
32-bit PV, and FRED turns 32-bit PV off. Xen uses the MSR_SPEC_CTRL write and the BHB sequence on Intel only. So on a
Zen 6 CPU that reports the expected "not affected" bits, Xen selects none of the PV entry actions and keeps IBPB on
context switch. I couldn't check what real Zen 6 parts report.

On a CPU without `BTC_NO`, Xen selects IBPB on entry for both PV and HVM guests by default (`spec_ctrl.c` lines
1079-1080). It does the same on a CPU affected by SRSO across the user/supervisor boundary when the SRSO microcode is
loaded and Xen doesn't use `SRSO_MSR_FIX` (lines 1088-1110). In a build with both PV and HVM support, which is the
default and the Qubes OS config, Xen then turns IBPB on context switch off, as `spec-ctrl=ibpb-entry` does. On such a
CPU, PV guests get no IBPB under FRED with the default options too. Xen fills `BTC_NO` in itself only on family 19h
CPUs (`cpu/amd.c` lines 1126-1134). On other CPUs it comes from CPUID.

Tracker commit `676ae588e037` said the default options lose nothing on AMD. That
holds only on CPUs that report the bits above.

XPTI and the PV forms of RSB stuffing, VERW and BHB clearing are also ignored under FRED when asked for. That matters
only on hardware that needs them. XPTI only helps on CPUs affected by Meltdown, and as far as I know no CPU with FRED is.
The emulated CPU reports `RDCL_NO`.

## Affected versions and workarounds

| Version | FRED default | Code |
|---|---|---|
| staging, stable-4.22, 4.22.0, 4.22.1 | on with AMD CPUs that have FRED, off otherwise | affected |
| stable-4.21, 4.21.1 to 4.21.3 | off unless `fred=1` | same entry and exit code |
| 4.21.0 and older | no FRED | not affected |

Qubes OS R4.4, still in development, builds Xen 4.22.0 and runs dom0 and the stub domains in PV mode. Its built-in Xen
command line is `ept=exec-sp spec-ctrl=unpriv-mmio`, without `ibpb-entry`. So whether a default install is affected
depends on the CPUID bits under Defaults. Qubes OS R4.3 ships Xen 4.19.6, which has no FRED code.

Booting with `fred=0` avoids the problem (see the IDT column). Hosts that keep FRED can boot with
`spec-ctrl=ibpb-entry,ibpb` instead. The boot log then lists `IBPB-ctxt` again, but entries from PV guests still get no
IBPB. To check a host, run `xl dmesg | grep -E 'event delivery|Xen settings|Support for PV VMs'`. The host gives PV
guests no IBPB when it uses FRED, its PV line lists `IBPB-entry` and its settings line lacks `IBPB-ctxt`.

## How to reproduce

1. Put these checkouts side by side in one work directory, with this folder's `scripts/` beside them:

   | Directory | Repository | Commit |
   |---|---|---|
   | `xen` | xen.git | `bc0508cfb96d` (or `RELEASE-4.22.0`) |
   | `qvx` | QubesOS/qubes-vmm-xen | `9b0525df4bcc` |
   | `xtf` | xtf.git, with `tests/pv-spec-entry-count` from this folder added | `453490df6f65` |
   | `bochs-src` | Bochs | `7b1baa792be0` |

2. Run `sh scripts/build-all.sh`. It builds Bochs with the counter, the Xen images with the qubes-vmm-xen config, and XTF.
3. Run `sh scripts/run-matrix.sh`. It boots each Xen image with its XTF test from a GRUB ISO in Bochs. The runs for this
   page are the `spec-entry-*` lines of its matrix.
4. Run `python3 scripts/summarize-runs.py runs summary.txt`. It prints the MSR writes between the markers for each run.

The scripts also build and run the images of a separate SYSENTER check, including its test-only arm. Each run directory
here holds the run's Xen serial log, MSR counts, Bochs configuration and metadata.

## Not tested

- Real AMD or Intel FRED hardware and Zen 6 CPUID values.
- A second domain. The boot log and the code show that IBPB on context switch is off, but I didn't measure it.
- The skipped VERW, RSB stuffing and LFENCE write no MSR, so for those there is only the source and the disassembly.
- Any cross-domain leak.
- On Intel, an NMI or #MC that hits Xen early in a VM exit runs without the MSR_SPEC_CTRL and RSB handling that IDT mode
  does there.  

## The build and emulation host

Ubuntu 24.04 with gcc 13.3.0 and GRUB 2.12. KSM was enabled. It doesn't affect these results: the emulator's clock
follows the instruction count, and every observation is a count or a flag, not a timing.

Models used: the finding by Gemini 4 Neon, the verification, tests, scripts and this page by Claude Opus 5.5, and the review of the report and of this page by GPT 6.3 Astra. Claude Opus 5.5 wrote the note on the Xen security team's answer, and GPT 6.3 Astra reviewed it.

Written with AI assistance: Gemini 4 Neon found this, Claude Opus 5.5 verified it and wrote the tests and this page with a review by GPT 6.3 Astra, and no person checked the results.
