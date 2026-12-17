# Speculation settings of the Qubes R4.3 Xen 4.19.6-9: boot tests and source checks

Xen reported the expected settings for all three workarounds. With an AMD Zen 2 CPU identity, `spec-ctrl=ibpb=1` adds the context-switch flush (`IBPB-ctxt`) to Xen's settings. With the same identity, `spec-ctrl=eager-fpu=1` adds `EAGER_FPU` to both guest lines. On the Intel host CPU, `spec-ctrl=bhb-seq=long` switches Xen from the short to the long branch-history sequence. Two options that an earlier analysis recommended change nothing: `spec-ctrl=ibpb-ctxt-switch=1` and `spec-ctrl=ibpb-entry=dom0,bhb-entry=dom0`.

These KVM boots show Xen's reported settings, not runtime flushes. None ran on real AMD hardware.

This folder includes sources for the [audit verdicts](../../docs/audits/xen-cpu-mitigations-review-2026-12-16.md#verification-of-17-december-2026) and read-only checks of two bare-metal Qubes OS 4.3.2 hosts.

## Results

| Boot | CPU identity | Extra Xen option | Decisive line |
|---|---|---|---|
| [c1](bootmatrix/c1-intel-stock.log) | Intel host CPU, family 6 model 0xAD | none | `BHB-Seq: SHORT`, `Other: IBPB-ctxt BRANCH_HARDEN`, `EAGER_FPU` on both guest lines |
| [c7](bootmatrix/c7-intel-bhb-seq-long.log) | Intel host CPU | `spec-ctrl=bhb-seq=long` | `BHB-Seq: LONG` |
| [c2](bootmatrix/c2-zen2-stock.log) | AMD Zen 2, family 23 model 49 | none | `Other: BRANCH_HARDEN`, `IBPB-entry` on both guest lines, no `EAGER_FPU` |
| [c3](bootmatrix/c3-zen2-ibpb-ctxt-switch.log) | AMD Zen 2 | `spec-ctrl=ibpb-ctxt-switch=1` | same as c2 |
| [c4](bootmatrix/c4-zen2-ibpb1.log) | AMD Zen 2 | `spec-ctrl=ibpb=1` | `Other: IBPB-ctxt BRANCH_HARDEN` |
| [c5](bootmatrix/c5-zen2-ibpb-entry-dom0.log) | AMD Zen 2 | `spec-ctrl=ibpb-entry=dom0,bhb-entry=dom0` | same as c2 |
| [c6](bootmatrix/c6-zen2-eager-fpu1.log) | AMD Zen 2 | `spec-ctrl=eager-fpu=1` | `EAGER_FPU` on both guest lines |
| [c8](bootmatrix/c8-zen2-ibpb-entry.log) | AMD Zen 2 | `spec-ctrl=ibpb-entry` | same as c2 |
| [c9](bootmatrix/c9-intel-fam18-stock.log) | Intel family 18 model 1 | none | no `EAGER_FPU`; then a panic in `init_intel` |

Zen 2 identity, stock and with `spec-ctrl=ibpb=1`:

```text
c2  (XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: BRANCH_HARDEN
c4  (XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
```

Xen 4.19.6 has no `ibpb-ctxt-switch` option. After `ibpb-entry=`, its parser accepts only the values for PV or HVM guests ([parser](source/02-ibpb-and-parser.txt)). Xen parses the command line before its console starts, so c3 and c5 log unchanged settings but no rejection message. Xen still keeps such early messages in its console ring, which `xl dmesg` shows in dom0. The nested dom0's `xl dmesg` starts with the built-in command line, which no serial log here has. So the check for rejected options in [WORKAROUNDS 15.3][wa153] works on an installed system. Plain `spec-ctrl=ibpb-entry` (c8) also adds a flush on entry from dom0, which the summary lines don't show.

The spoofed family 18 identity caused Xen 4.19.6-9 to panic on a page fault at address 0 in `mcheck_init`, called from `init_intel`. This says nothing about real family 18 CPUs. Its settings show what the source says, no eager FPU outside family 6.

## Setup

| Part | Details |
|---|---|
| Xen binary | from the signed `xen-hypervisor-4.19.6-9.fc41` package of Qubes R4.3: Xen 4.19.6, built 15 Dec 2026 20:53:02 UTC, build-id `893686539984cf2275dd415f89754cb2c87dede0` |
| Same binary in a Qubes dom0 | the [nested re-check][nested] installed the same six packages after `rpm -K` reported `digests signatures OK`, and its boots show the same build-id. Its `xl dmesg` shows `Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio`, which Xen prints before the serial log starts |
| dom0 kernel | the kernel and initrd of the Qubes OS R4.3.2 installer, only to get Xen through its boot summary |
| Xen command line | the Qubes OS default (`dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`), a serial console, and at most one extra option |
| Virtual machine | QEMU with KVM, 2 vCPUs, 3 GiB, `mem-merge=off`. CPU identities `host` (Intel family 6 model 0xAD), `host,vendor=AuthenticAMD,family=23,model=49` and `host,family=18,model=1` |
| Host | a KVM host with an Intel family 6 model 0xAD CPU, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, 17 Dec 2026 16:53 UTC. KSM, which merges identical memory pages, was off (`ksm_run=0` in every `.meta` file) |

Xen chooses settings for the AMD identity, but the Intel host lacks SVM, so Xen offers no HVM guests. The hardware behaviour is Intel's.

## Reproduce

`bootmatrix.sh` boots each case and keeps the serial log of Xen. It needs the Xen binary, unpacked from `/boot/xen-4.19.6.gz` in the package, and the kernel and initrd of the installer. Set the paths at its top. Then compare the lines:

```sh
grep -a -E 'CPU Vendor|Xen settings|Support for' bootmatrix/*.log
```

## Source checks

The excerpts come from the 4.19.6-9 build: Xen tag `RELEASE-4.19.6` at 54ee7c511ae7, with the 84 patches of qubes-vmm-xen `release4.3` at 60777e871b5a. All 84 applied with `--fuzz=0`. Two excerpts use Xen staging at 5ff7769ab68d or Linux master as well.

| File | What it shows |
|---|---|
| [01-eager-fpu.txt][s01] | eager FPU by default only on Intel family 6, except the listed Atom and Knights models |
| [02-ibpb-and-parser.txt][s02] | IBPB on entry for PV and HVM guests on AMD CPUs with Branch Type Confusion or SRSO; then no IBPB on context switch; the option parser |
| [03-bhi-and-docs.txt][s03] | the hardware control `BHI_DIS_S` where available, else the short sequence; the documentation of `bhb-seq=` and of dom0 being left out of `ibpb-entry` "for performance reasons" |
| [04-its-rfds.txt][s04] | Xen's ITS and RFDS model lists, and the matching rows of Linux master's vulnerability table |
| [05-xstate.txt][s05] | with lazy switching, only the non-lazy state (PKRU, MPX) is restored at a switch, unless the save area is compacted |
| [06-topology-and-staging.txt][s06] | topology from CPUID leaf 0xB only, in 4.19.6 and staging; no eager-FPU option left in staging |
| [07-misc.txt][s07] | `ept=exec-sp` in the built-in command line, no LAM, UAI or LASS in the feature list, ATS off by default, lock hardening off by default |
| [08-tracker-checks.txt][s08] | quotes from XSA-263, XSA-304 and XSA-479, the 2025 follow-up on hertzbleed.com, the PV L1TF check of 4.19.6 with its documented default, and the R4.3 build configuration |
| [literature.txt][slit] | the Linux 4.9 and 4.10 FPU code, Xen commit 70a6abd2cd, AMD-SB-1038, Qubes commit 81eb611, and the two citations that couldn't be checked |

## Bare-metal hosts

[host1](baremetal/host1-xen-4.19.6-7.txt) and [host2](baremetal/host2-xen-4.19.6-9.txt) are two Qubes OS 4.3.2 hosts with an Intel Xeon E-2386G (family 6 model 0xA7), KSM off, read on 17 Dec 2026 17:01 UTC without any change. Host 1 runs `xen-hypervisor-4.19.6-7` and is the host of the [live check of 16 December](../../docs/audits/xen-cpu-mitigations-review-2026-12-16.md#live-check-on-a-bare-metal-qubes-host). Host 2 runs 4.19.6-9. Both print the same lines, among them:

```text
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
```

`threads_per_core` is 1 on both, so `smt=off` is in effect.

## Not tested

- Real AMD hardware, and an Intel CPU of family 18 or later.
- Whether the flushes happen at run time, and what they cost.
- HVM guests with the AMD identity.

Only host names, lab paths and the lab name were replaced in the logs and scripts.

[nested]: ../QubesOS__qubes-issues__11369-recheck/xen-4.19.6-9-nested/README.md
[wa153]: ../../advisories/WORKAROUNDS.md#153-how-to-set-check-and-remove-a-xen-boot-option
[s01]: source/01-eager-fpu.txt
[s02]: source/02-ibpb-and-parser.txt
[s03]: source/03-bhi-and-docs.txt
[s04]: source/04-its-rfds.txt
[s05]: source/05-xstate.txt
[s06]: source/06-topology-and-staging.txt
[s07]: source/07-misc.txt
[s08]: source/08-tracker-checks.txt
[slit]: source/literature.txt

Models used: the boot tests, source reading and bare-metal checks by Claude Opus 5.5, the added source checks and this text by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance.
