# Xen grant, time-area and host-panic source defects (#11327)

**Status, 2 December 2026: no guest-triggered host panic, page corruption, or patched Xen result was demonstrated in a running Qubes hypervisor.** The old `00c`/`00f` default-install CRITICAL/HIGH QSB classifications are **withdrawn as established classifications**. **Withdrawing those QSB labels does NOT mean the code is clean:** all seven Xen 4.19.6 Ring -1 defects (`XEN-419-M5-02` `hvm/grant_table.c:49`, `W22-01` `domain.c:1595-1612` / `time.c:1666-1671`, `W2-1-01` `compat/memory.c:122,516`, `W2-1-02` `domain.c:1008,1069` via `libxl_domain.c:1580` before `rename()`, `W22-02` `pv/emul-priv-op.c:1395-1414` / `decode.c:1125`, `W22-04` `x86_emulate.c:7397-7490` on AMD lazy-FPU hosts, and `M5-03`/`W22-03` `ioreq.c:103,1275` + `W2-1-03` `p2m-pod.c:770,881` -> `asm/p2m.h:1032`) and both C `xenstored` UAFs (`tools/xenstored/domain.c:931, 1116`, where Qubes 4.3 runs C `/usr/sbin/xenstored` as `root` but blocks the soft-reset `xenstored` path via `libxl` patches `0612`/`1003`/`0618`) are **verified present in upstream/deployed source** (`xen-hypervisor-4.19.6-6.fc41` confirmed matching `r4.3/security-testing` in live `dom0` on 2 December 2026; AWS lab host CPU is Intel Xeon 6975P-C). They remain separate source defects lacking live hypervisor reproduction and built/booted fixes, not one verified exploit chain.


> **10 December 2026 upstream `xen.git` cross-check:** Three of the seven hypervisor defects above are now fixed upstream on `xen.git` `staging` and `stable-4.17..4.22`: `XEN-419-M5-02` (`replace_grant_p2m_mapping`) in **XSA-543** (`CVE-2026-142564`, shipped in Qubes `xen-hypervisor-4.19.6-7` / [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt)), `W22-04` (`vcvtps2ph` `get_fpu()`) in **XSA-542** (`CVE-2026-142563`, 3 December 2026), and `W2-1-02` (`arch_domain_soft_reset` `shared_info` reference count) in **XSA-548** (`CVE-2026-142565`, 9 December 2026), plus the `p2m_pod_zero_check_superpage` part of `W2-1-03` in `staging` commit `ca76983599`. This note makes no claim about who reported those XSAs, and its original booted-reproduction scope boundary below stands unchanged.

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
