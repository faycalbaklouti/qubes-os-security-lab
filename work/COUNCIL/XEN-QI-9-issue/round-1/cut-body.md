### Qubes OS release

R4.3 with `xen-hypervisor 4.19.6-9.fc41`, and R4.4 development with `xen 4.22.0-1`

### Brief summary

A qube with a compromised kernel can make a host CPU stop running other vCPUs by setting a single-shot timer far in the future. Xen converts that deadline to TSC ticks without an upper bound, so the result overflows to a deadline in the past while the timer stays pending. In one run, dom0 had a vCPU on that CPU and stopped responding.

This needs Xen to use the TSC-deadline timer, which it does by default on CPUs that have one (`xl dmesg` shows `TSC deadline timer enabled`). The overflow occurred on an upstream Xen release build under KVM with an emulated TSC-deadline timer, not on Qubes OS or real hardware. The Qubes R4.3 (4.19.6) disassembly shows the same unchecked shift.

No security impact demonstrated: the effect is denial of service.

### Steps to reproduce

1. Open the proof pages: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__stime2tsc-overflow/README.md and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__kits-2026-12-15/README.md
2. Run the scripts `scripts/far_run.sh`, `scripts/sshot_run.sh`, `scripts/wave1.sh` and `scripts/wave2.sh`.
3. The XTF tests are `xkp-sshot-far`, `expu19v-timer-check-main` and `expu19v-timer-reach-main`, and the unit test of the conversion is `verify_exp_u19_ver_unit`.

### Expected behavior

Other vCPUs on that CPU, including dom0's, keep running.

### Actual behavior

After a PV guest set a timer 2^62 ns ahead, a guest pinned to the same host CPU got no CPU time during the 40-second test. With saturation instead of wrapping, the pinned guest finished in 2 seconds.

### Additional information

No XSA through XSA-552 (15 Dec) covers this. In staging 4d908c5ec8 of 18 Dec and in stable-4.22 59e7e39179, `stime2tsc()` passes the time difference to `scale_delta()` with no upper bound. `stime2tsc()` sits at staging lines 1179-1199 of `xen/arch/x86/time.c`. stable-4.19 f671f965a5 clamps the difference only at 0. The `VCPUOP_set_singleshot_timer` handler in `xen/common/domain.c` (staging lines 2263-2288) checks only for a time already in the past.

Qubes release4.3 patches 0304, 0305 and 0603 touch `xen/arch/x86/time.c` but change neither the conversion nor timer programming.

Separate runs showed that 64-bit HVM and PV guests can set such timers and reach the overflow. In an HVM qube the deadline can also come from `MSR_IA32_TSC_DEADLINE`. PVH guests were not tested, though they use the same hypercall. Which Qubes hosts lack the TSC-deadline timer was not checked.

It was reported to security@xenproject.org on 16 Dec, without a patch and public from the start. The Xen security team acknowledged it the same day. No advisory or fix is public as of 21 Dec. Xen treats guest-induced host denial of service as a security issue, so an XSA is possible.

No workaround known.

Written with AI assistance: AI agents found and tested the bug and checked these facts, Claude Opus 5.5 wrote the text and GPT 6.3 Astra reviewed it.
