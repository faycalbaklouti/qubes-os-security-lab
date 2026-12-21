# Xen in R4.3: with lazy FPU switching, a qube can see when the qube before it on the same core used AVX

Security grounds: an unprivileged process in a qube can tell whether the qube that ran just before it on the same physical core left AVX register state in use. It can't read what those registers held. The boundary is the isolation between qubes. The precondition is lazy FPU switching in Xen 4.19.6. Going by the Xen source, R4.3 uses it by default on AMD CPUs, on Intel CPUs outside Family 6 and on some Intel Atom and Knights models. It was shown on a bare-metal Intel Xeon E-2386G with lazy switching forced on and both qubes pinned to one core. There, the observing qube told AVX2 and OpenSSL SHA-512 bursts in the other qube apart from idle windows in 20 of 20 windows per run, in four runs, with no false positives. Nothing was measured on AMD hardware.

That changed on 17 December 2026: the same probes ran on a bare-metal AMD Ryzen 7 9700X (Zen 5) with Xen 4.19.6-9, where lazy switching is the default. They showed the signal in PVH and HVM qubes and in PV domains, and with `spec-ctrl=eager-fpu=1` none of 11,152,328,511 reads did ([record](../../proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md)). On that host eager switching made no load slower beyond the spread between boots, and two loads ran faster ([cost record](../../proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/README.md)).

The Qubes OS [Data leaks][leaks] page treats side channels between qubes as a known limit: it says the only full protection is probably to pause or shut down the other qubes during sensitive work. So this page is in folder `02`, outside the Qubes OS threat model.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`). Only activity shows, no register contents. The observer learns about whichever vCPU ran before it on that core. The default case on AMD was measured on one bare-metal Zen 5 host. |
| **Affected** | R4.3 (Xen 4.19.6) on CPUs where Xen chooses lazy switching, which `xl dmesg` shows (see below). Not R4.4: Xen 4.22.0 always switches eagerly. |
| **How it was proven** | Bare metal: an Intel Xeon E-2386G with KSM off, two boots with `spec-ctrl=eager-fpu=0` and two stock boots with eager switching as the control. The [first record][first] agrees, including its nested Intel Family 15 boot (KSM on at the outer host). A [nested re-check on Xen 4.19.6-9][nested] with a spoofed AMD Zen 2 CPU identity agrees too (KSM off). |
| **Shown on AMD** | Bare metal: an AMD Ryzen 7 9700X (Zen 5) with Xen 4.19.6-9 and its default lazy switching, in PVH and HVM qubes, with KSM off ([record][amd-zen5]). |
| **Verified fix** | No patch. The workaround below, `spec-ctrl=eager-fpu=1`, removed the signal in that nested boot and on the AMD host. Eager switching cost nothing measurable on the Xeon, and on the AMD host no load got slower beyond the spread between boots ([cost record][amd-cost]). |
| **Upstream** | Part of the feature request [QubesOS/qubes-issues#11369][i11369]. Since 21 December 2026 its description has the AMD results and asks for eager switching by default in R4.3. Our [comment][c] has the Intel results. |

The [re-check record][re] lists runs, probes and source lines. The [audit notes][notes] cover all results.

[first]: ../../proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md
[re]: ../../proofs/QubesOS__qubes-issues__11369-recheck/README.md
[notes]: ../../docs/audits/exp-u57-2026-12-15.md
[i11369]: https://github.com/QubesOS/qubes-issues/issues/11369
[c]: https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383
[c16]: https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7783532668
[nested]: ../../proofs/QubesOS__qubes-issues__11369-recheck/xen-4.19.6-9-nested/README.md
[amd-zen5]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md
[amd-cost]: ../../proofs/QubesOS__qubes-issues__11369-amd-zen5-eager-fpu-cost/README.md
[boots]: ../../proofs/QubesOS__qubes-vmm-xen__4.19.6-9-spec-ctrl/README.md
[leaks]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html
[commit]: https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=70a6abd2cd17f11b8de29ca5782233e430e97d9a
[xsa]: https://github.com/QubesOS/qubes-vmm-xen/compare/9a0e6ec386ae5e0960a63c665147bf8c67abe0b7...60777e871b5ad8871caacfd3199f9fceec5b7fde

## Impact

With eager switching, Xen immediately restores the next vCPU's full FPU and vector register state. With lazy switching, Xen restores at most a small part and leaves the rest until that vCPU next uses the FPU. So the AVX registers still hold the state that the previous vCPU left. An ordinary program reads the `XINUSE` bits with an unprivileged instruction (`XGETBV` with ECX set to 1), and those bits show whether that state is in use.

Qubes that put PKRU state in XCR0 see the signal too, and the tested Fedora 44 qubes did, with `XCR0=0x2e7`. For such a vCPU, Xen restores the full state only from a compacted save area, which guests never get. So it restores only the PKRU and MPX state ([source lines](../../proofs/QubesOS__qubes-issues__11369-recheck/README.md#what-the-xen-source-says)).

What limits it:

- The signal is one bit of activity: whether AVX state was in use.
- The observer learns only about the vCPU that ran before it on that core. The tests pinned both qubes to one core, so they don't show how often a given qube runs just before the observer on a system with other load.
- Many programs use AVX, so the signal shows bursts of such work, not what the work computed.

## Am I affected?

Run these in dom0, soon after a boot, because `xl dmesg` keeps only the newest part of Xen's log. First the Xen version:

```sh
xl info | grep xen_version
```

Only Xen 4.19 (R4.3) has lazy switching. Then the protections that Xen listed at boot:

```sh
xl dmesg | grep 'Support for'
```

If the command prints both lines and neither contains `EAGER_FPU`, Xen switches lazily and this page applies. If it prints nothing, the start of the log is gone, so run it again right after the next boot. On the tested Xeon, which gets eager switching by default, a [stock boot](../../proofs/QubesOS__qubes-issues__11369-recheck/logs/b5-xen-dmesg-fpu.txt) printed:

```text
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
```

A [nested boot](../../proofs/QubesOS__qubes-issues__11369-xen-mitigations/logs/nested-amd-fam25/amd-fam25-arm1-meta.log) with an AMD Family 25 CPU model printed these lines, without `EAGER_FPU`:

```text
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
```

The other words in these lines depend on the CPU.

## Workaround

On R4.3, turn on eager switching with the Xen option `spec-ctrl=eager-fpu=1`. In dom0, add it inside `GRUB_CMDLINE_XEN_DEFAULT="..."` in `/etc/default/grub`, then regenerate the GRUB configuration and reboot:

```sh
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
sudo reboot
```

[WORKAROUNDS.md, section 15](../WORKAROUNDS.md#15-optional-cpu-side-channel-hardening-boot-options) describes the same steps for other Xen options, including older UEFI installations. Don't carry the option over to R4.4: going by the source, Xen 4.22 reports it as an invalid value.

Eager switching is the default on the tested Xeon. There, a boot with lazy switching saved no measurable time in hypercall loops, qrexec calls, 1 GiB transfers, qube starts or two qubes running AVX2 on one core. The cost on a CPU that switches lazily by default wasn't measured. Upstream Xen removed lazy switching for 4.22 (commit [70a6abd2cd][commit]).

On Qubes R4.3 Xen 4.19.6-9, booted under KVM with a spoofed AMD Zen 2 identity, both `Support for` lines gained `EAGER_FPU` ([record][boots]). This wasn't real AMD hardware.

## Verify the fix

After the reboot, both `Support for` lines should contain `EAGER_FPU`, and Xen should report no invalid option:

```sh
xl dmesg | grep 'Support for'
xl dmesg | grep 'has invalid value'    # prints nothing when Xen accepted every option
```

For a direct test, the [re-check record](../../proofs/QubesOS__qubes-issues__11369-recheck/README.md#reproduce) has the probes and the scripts that pin two throwaway qubes to one core and count the reads that show AVX state in use. With eager switching on the Xeon, none of 7,954,615,477 reads in 18 runs showed it. The first record has a [nested boot with an Intel Family 15 CPU model](../../proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md#nested-runs-stock-boots-and-one-eager-fpu-boot), where lazy switching is the default. There, 63,722 of 698,813 reads showed it in the covert test, and with `spec-ctrl=eager-fpu=1` none of 8,031,080 reads did. The [nested re-check on Xen 4.19.6-9][nested] used a spoofed AMD Zen 2 CPU identity, where lazy switching is the default. On the stock boot, 1,060,130,105 of 2,249,179,456 reads showed it, and with `spec-ctrl=eager-fpu=1` none of 2,217,105,984.

## Fix state

No patch was sent. [QubesOS/qubes-issues#11369][i11369] asks which of four Xen settings Qubes OS should change, and eager switching in R4.3 is one of them. A default would belong in the R4.3 build only, in its built-in command line or its GRUB default, because Xen 4.22 doesn't accept the option. The issue has the `security` label. Our [comment of 16 December][c16] recommends eager switching as the one default to change. On 21 December 2026 the audit added the AMD results and that proposal to the issue's description. No maintainer had commented by then.

The qubes-vmm-xen `release4.3` branch moved to Xen 4.19.6-9 on 15 December 2026. Its [new patches][xsa], for XSA-537, XSA-538 and XSA-552, don't change the FPU code.

## What was not tested

- AMD CPUs other than that one Zen 5 host. Going by the Xen source, R4.3 switches lazily by default on all AMD CPUs.
- The cost of eager switching on CPUs that switch lazily by default, other than that Zen 5 host.
- Qubes that aren't pinned to one core, on a system with other load.
- Register contents: the probes read only the `XINUSE` bits.

An earlier source review in this tracker describes the same code as finding 04 of [its report](../../audit/tcb/novel-microarchitectural-flaws-qubes-xen.md). Its statements beyond the `XINUSE` bits were not tested.

Models used: first measurements by Gemini 4 Neon, re-check measurements, source reading and this text by Claude Opus 5.5, a source check by Claude Fable 5.2, review by GPT 6.3 Astra. The nested re-check of 17 December and the lines about it by Claude Opus 5.5, reviewed by GPT 6.3 Astra. The 21 December upstream state by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance.
