# Tracker note from XEN-CPU-SIDECHAN-EVAL-20261217-ver (17 Dec 2026)

Internal note for the tracker owner. Nothing here goes to an upstream project: the one change the Stage 1 lane recommends is already our posted recommendation on QubesOS/qubes-issues#11369 (comment 7783532668, 16 Dec), and the other items are background or hardening with no security impact shown.

## 1. Don't create `docs/xen-cpu-sidechannel-evaluation.md`

The Stage 1 summary asks for a new user-facing page. It would repeat `docs/audits/xen-cpu-mitigations-review-2026-12-16.md`, which already covers the same four defaults, the same residual risks and the same recommendation. If anything from Stage 1 is added to the existing page, apply the corrections in section 2 first.

## 2. Corrections to the Stage 1 analysis (ANALYSIS.md) before any reuse

| Stage 1 text | What is true | Evidence |
|---|---|---|
| "Users on AMD Zen 1-4 can pass `spec-ctrl=ibpb-ctxt-switch=1` (documented in WORKAROUNDS.md 15.1)" | Xen 4.19.6 has no such option. Booting with it changes nothing (no `IBPB-ctxt` in `Xen settings`). The option that works, and the one WORKAROUNDS 15.1 documents, is `spec-ctrl=ibpb=1`. | `raw/bootmatrix/c3-zen2-ibpb-ctxt-switch.log`, `c4-zen2-ibpb1.log`, `raw/source/02-ibpb-and-parser.txt` |
| Roadmap row 7(e): `spec-ctrl=ibpb-entry=dom0,bhb-entry=dom0` "works today on stock 4.3.2" | After `ibpb-entry=` and `bhb-entry=` the parser accepts only `pv` or `hvm`. Booting with it changes nothing. WORKAROUNDS 15.3 already says so. | `raw/bootmatrix/c5-zen2-ibpb-entry-dom0.log`, `raw/source/02-ibpb-and-parser.txt` |
| Xen falsely synthesises `ITS_NO` on models 0x7D, 0x9D and 0x8A and `RFDS_NO` on 0x8A; roadmap row 3(b) asks for an upstream fix | Xen's lists match Linux master's vulnerability table: Linux marks Lakefield (0x8A) with neither ITS nor RFDS, and has no row for 0x7D or 0x9D. The claim rests on core-type reasoning only. Drop it. | `raw/source/04-its-rfds.txt` |
| "Subtle XSAVE compaction bug" that leaves x87/SSE/AVX state live when the guest uses PKRU | Not a separate bug. In lazy mode Xen restores only the non-lazy components (PKRU) on a switch and leaves the rest for the `#NM` path. That is the lazy design. The effect (XINUSE visible across qubes even with `CR4.PKE=1`) is real and is part of the lazy-FPU item. | `raw/source/05-xstate.txt` |
| Island+Reload (uASC '27) and *Scheduled Disclosure* (IEEE S&P 2025) citations | Not verified in this lane: the Island+Reload page answered with a bot challenge, and the second paper was not fetched. Keep them out of user-facing text until someone reads them. The CRADLE PDF exists at the cited URL. AMD-SB-1038 / CVE-2022-23823 is confirmed on AMD's page. | lane transcript, webfetch results |

## 3. WORKAROUNDS section 15: options now boot-tested

WORKAROUNDS 15.1 and 15.2 say "This was not tested on real hardware." That is still true. They have now been boot-tested with the signed Qubes R4.3 `xen-hypervisor-4.19.6-9` binary under KVM with a spoofed CPU identity (Zen 2 for 15.1, the host's Intel family 6 model 0xAD for 15.2), and the options do what the section says:

| Option | `Xen settings` / `Support for` line before | after |
|---|---|---|
| `spec-ctrl=ibpb=1` (Zen 2 identity) | `Other: BRANCH_HARDEN` | `Other: IBPB-ctxt BRANCH_HARDEN` |
| `spec-ctrl=bhb-seq=long` (Intel 0xAD) | `BHB-Seq: SHORT` | `BHB-Seq: LONG` |
| `spec-ctrl=eager-fpu=1` (Zen 2 identity) | `Support for PV VMs: MSR_SPEC_CTRL IBPB-entry` | `Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU IBPB-entry` |

A possible one-line addition to each subsection: "Checked by booting the Qubes R4.3 Xen 4.19.6-9 binary in a virtual machine with that CPU identity; not on real hardware."

## 4. Lazy FPU re-check on Xen 4.19.6-9

See the verifier SUMMARY.md, row 1. The nested Qubes R4.3.2 runs on 4.19.6-9 can be added to the review page's evidence if the tracker owner wants the current build covered. The bare-metal numbers on that page came from 4.19.6-7.

## 5. Tag on #11369

Maintainers labelled QubesOS/qubes-issues#11369 `security`; our title ends `[feat:mid]`. The rule of 14 Dec asks for a stated reason when our tag is below a maintainer's security label. The reason, from this verification: the only demonstrated cross-qube effect is an activity signal (which register sets the previous qube on the core used), no secret has been recovered, and upstream Xen removed lazy FPU in 4.22 for performance and complexity reasons, without an advisory. A judge who prefers the kind to follow the maintainers' label would use `[sec:low]`.
