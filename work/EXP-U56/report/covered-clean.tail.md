
## After 4.22.0: what the R4.4 development build lacks

`xen-hypervisor-4.22.0-1.18` is 4.22.0 plus the Qubes queue and the XSA-515 and XSA-523 patches. 4.22.1 brings XSA-509, 510, 511, 516, 517, 518, 524, 525 and 535 and twelve non-advisory fixes; XSA-542, 543 and 548-551 and five non-advisory fixes are newer than 4.22.1. Details and the per-commit table: `notes/tracker-note-rdevel-xen-4.22.md`. Every XSA fix after 4.22.0 has a `stable-4.19` backport, except XSA-519/520 and 437/519 (Arm or grant cache flush, not built on x86) and XSA-514 (C xenstored live update). XSA-544 and XSA-546 (Qubes "Yes", QSB-129) are Linux driver advisories, not hypervisor fixes.

## XTF

Same runner on both versions (`scripts/xtf-run.py`): the four categories `xtf-runner` runs by default (functional, utility, special, xsa; in-development left out), one throwaway domain per test named `e2e-exp-u56-xtf-<env>-<test>`, result from `xl console` or, when the console attach lost the race, from the xenconsoled log. Qubes dom0 has no QEMU, so HVM-environment tests boot as PVH (the binaries carry `XEN_ELFNOTE_PHYS32_ENTRY`). A first run that booted them as HVM failed to create every HVM test ("device model did not start: -3"); its results are kept in `xtf-results/results-4.19.6-7-run1-hvm-as-hvm.json`.

| Version | Host | boot_id | Window (UTC) | SUCCESS | SKIP | CREATE-FAILED | FAILURE | ERROR | NO-RESULT |
|---|---|---|---|---|---|---|---|---|---|
| `xen-hypervisor-4.19.6-7` | standing shared lab | `bc0c5942-3438-4f30-a797-90a308f0e0b7` | 04:14:04-04:14:54 | 88 | 27 | 27 | 1 | 1 | 3 |
| `xen-hypervisor-4.22.0-1.18` | private R4.4 overlay on aws4 | `af9dff9f-c08a-490b-bf41-d0ad8647aa9f` | 04:14:04-04:16:15 | 88 | 27 | 27 | 1 | 1 | 3 |

All 147 test instances give the same result on both versions. The non-SUCCESS results have the same cause on both:

| Tests | Result | Cause |
|---|---|---|
| 13 `pv32pae-*` in the XSA set, 9 in the others | CREATE-FAILED | `CONFIG_PV32` off in the Qubes build |
| 3 `invlpg~shadow`, 2 `xsa-168~shadow`/`xsa-173~shadow` | CREATE-FAILED | `CONFIG_SHADOW_PAGING` off |
| `hvm32-fep` | FAILURE | the test checks for the forced-emulation prefix; `CONFIG_HVM_FEP` off |
| `pv64-xsa-255` | ERROR | needs grant table v2; Qubes caps the grant version at 1 |
| `hvm32-xsa-472-1/2/3` | NO-RESULT (#GP in the test) | Viridian MSRs, which a PVH guest doesn't have |
| 22 tests (`fep`-dependent parts of cpuid, cpuid-faulting, swint-emulation, umip, fpu-exception-emulation and similar) | SKIP | they print that the forced-emulation prefix isn't available, or end after their non-FEP part |
| 5 tests | SKIP | PV superpages not available, linear page tables disallowed, no HPET in a PVH guest, DBEXT not on this CPU, and xsa-462's own "probably not vulnerable" skip |

Every XSA that XTF probes (newest XSA-472) is fixed in `RELEASE-4.19.6` (git history checked before running the XSA set on the shared lab). finding-01 has three XTF tests of its own (`pv-ldt-return`, `pv-ldt-return-2vcpu`, and `pv-ldt-return-xdom` with `pv-pf-spin`), kept in `finding-01/poc/`. No other candidate needed one: the only design gap needs a CPU feature the labs don't expose and an altp2m or introspection setup Qubes doesn't use.

## Fuzzing

Xen's own harnesses from `tools/fuzz`, built with clang, libFuzzer and ASan (no UBSan) from the `RELEASE-4.19.6` and `RELEASE-4.22.0` trees (`fuzz/fuzz-build.sh`). The instruction-emulator harness is upstream's `libfuzzer-harness`, with its make rule added to 4.19.6, which predates it. The CPU-policy fuzzer is a small libFuzzer wrapper around `check_policy()` from upstream's AFL harness. Host aws3, boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, KSM on (it doesn't change a fuzzing result). Fork mode, 7 jobs for the emulator and 1 for the policy fuzzer per version, about 6 hours each; the emulator campaigns were restarted twice from their saved corpora (incidents in `SUMMARY.md`).

| Campaign | Fuzzing time (s) | Executions | Coverage (edges) | Features | Corpus | Crashes | Timeouts | OOMs |
|---|---|---|---|---|---|---|---|---|
| emulator, 4.19.6 | 21,570 | 301,589,323 | 17,567 | 18,260 | 9,396 | 0 | 3 | 0 |
| emulator, 4.22.0 | 21,570 | 360,715,999 | 18,381 | 18,662 | 9,703 | 0 | 4 | 0 |
| CPU policy, 4.19.6 | 21,620 | 3,782,575,727 | 367 | 289 | 47 | 0 | 0 | 10 |
| CPU policy, 4.22.0 | 21,656 | 3,710,613,219 | 354 | 274 | 48 | 0 | 0 | 6 |

No crash in either version. The 13 timeout artifacts that libFuzzer kept (5 and 8) each finish in under 0.031 s with exit code 0 and no sanitizer report when run alone on both builds (`fuzz/triage/final/summary.txt`), so they came from host load during the run. The OOMs come from the wrapper: upstream's `check_policy()` frees `leaves` but never `msrs` (48 bytes per call, `tools/fuzz/cpu-policy/afl-policy-fuzzer.c` 25 and 86, unchanged in staging). That doesn't matter under the AFL main it was written for, but a fork-mode job of about 32 million runs reaches the 2,560 MB RSS limit. The saved OOM artifact is the empty input, which runs cleanly alone. The 4.22.0 emulator harness reaches more edges, which fits the new decoder cases. Corpora, logs, statistics and triage: `fuzz/fuzz-pack.tgz` (sha256 `6288ffa71fa3d020155a2093c6d5e90258c23c4104b2b87d0cb09cedb1320d5e`) and `fuzz/stats.md`.

## Live checks

The private overlay `u56x` of the R4.4 base image (aws4, 4 vCPU, 12 GiB, KSM on at L0, L0 boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`) was booted three times: for the 4.22.0 XTF run above (dom0 boot_id `af9dff9f-c08a-490b-bf41-d0ad8647aa9f`), at 05:36-05:38Z for the finding-01 probe `pv-ldt-return` (dom0 boot_id `4db99a0d-f687-440f-bfb2-7e1ef7bfe266`: SUCCESS with `Using IDT event delivery`), and at 07:10-07:12Z only to copy the R4.4 dom0 kernel `6.18.66-2.qubes.33.fc41`, its modules and the Xen 4.22 tools for the two-domain run in Bochs (dom0 boot_id `9f96bc69-d0e8-4cbd-a727-9783bcac3086`). The same probe passed on the shared 4.19.6-7 lab at 04:54Z. None of these CPUs has FRED, so finding-01's three arms (stock, line swapped, swapped back) and the IDT controls ran on an emulated FRED CPU instead: Bochs on aws3, results in `finding-01/report.md`.

On the R4.4 overlay, Xen doesn't list "EPT Paging-Write" among the supported VMX features (`xtf-results/u56x/vmx-features.txt`, filtered for EPT, HAP and paging-write lines; the string is printed by `vmcs.c` line 200 when present), so the `r_pw` path can't be exercised there. The other labs run Xen 4.19, which predates the feature.

## Cleanup

- `u56x`: dom0 powered off 04:20:24Z, QEMU gone, `/srv/e2e/u56x` removed; aws4 back to 3/5 private labs.
- Standing shared lab: `/root/e2e-exp-u56-xtf` removed, 0 `e2e-exp-u56-*` domains, the 120 xenconsoled logs with prefix `guest-e2e-exp-u56-xtf-` removed.
