# Xen grant, time-area and host-panic source candidates (#11327)

**Status, 2 December 2026: no guest-triggered host panic, page corruption, or patched Xen result was demonstrated in a running Qubes hypervisor.** The old `00c`/`00f` default-install CRITICAL/HIGH QSB classifications are **withdrawn as established classifications**. These are distinct source-level hypotheses, not one verified exploit chain. The stored Qubes package/Xen version came from earlier lab records; the preserved dom0 currently answers neither verified transport, so `latest` + `security-testing` freshness cannot now be checked.

## Read the original evidence at its actual tier

- [Trace 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) contains **standalone C models**, not observed Xen guest hypercalls against a patched hypervisor. Its `model_01_vcpu_time_uaf.c` model recorded a pre-fix ASan UAF and a clean separately compiled fixed-model run. That observation does not prove a 32-byte Xen write into a freed host page on Qubes OS 4.3.2.
- The trace's “POST-FIX” runs for **models 02, 03 and 04 aborted or segfaulted**, too. Their runner defined `FIXED`, while those model fix branches use `#ifdef PATCHED`. The originally asserted pre-fail → post-pass for those cases is **RETRACTED**, not silently repaired. No saved run compiles and executes the real Xen `x86_emulate`/`decode.c` on these inputs. Source review and an installed binary's disassembly remain different, narrower observations.
- Historical patches [`02`](../../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch)–[`09`](../../patches/fourth-pass/09-xen-419-p2m-pod-ioreq-superpage-and-gnttab-ro.patch) passed an **application-only** check against copied snapshots. They were **not** built into a Xen hypervisor or booted in the Qubes lab. Do not apply them as a ready security update based on the old “PASS” column. A direct Fable hostile verifier refused or was unavailable; that is not approval.

## Safe read-only scope check (not a vulnerability test)

In dom0, if it is available on **your** Qubes system, these commands report the installed Xen version and configured VM vCPU counts:

```bash
rpm -q xen-hypervisor
qvm-ls --fields NAME,VCPUS
```

The output alone cannot show that any candidate panic or time-area race is reachable; do **not** deliberately trigger Xen panics on a shared system. Likewise, changing a VM's vCPU count or editing the Xen `spec-ctrl=eager-fpu=1` boot argument has **not** been verified here as a safe workaround. Configuration changes and reboots are not appropriate solely on the strength of these model logs.

## Minimum maintainer verification before a security/patch claim

1. Separate grant type checks, time-area lifetime, compat memory, soft reset, PV instruction emulation, ioreq null access, PoD, and platform-specific FPU handling into **distinct** source changes with exact trust and vCPU/platform scopes.
2. For each, compare a failing test tied to **real upstream Xen code** before with a passing test after, using the *correct* preprocessor switch. Show the tested branch's current upstream SHA, compiler/sanitizer flags, actual hypervisor/toolstack build, and unchanged legitimate HVM/PVH boot/I/O behavior. Do not call a `patch --dry-run` a tested fix.
3. If a live availability check is necessary, do it only in a **separate throwaway Xen host/VM pair**, never by panicking the preserved shared Qubes dom0 or important system qubes. Record its full console and installed package hashes before and after; preserve surprising failures and independent Fable + Gemini challenges.

The old [`00c`](../../advisories/01-in-qubes-threat-model-qsb/00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md) and [`00f`](../../advisories/01-in-qubes-threat-model-qsb/00f-HIGH-xen-ring-minus-1-guest-host-panics.md) advisory URLs now serve as historical corrections, not approved QSBs. **No security impact was demonstrated in the real hypervisor for these specific claims.**
