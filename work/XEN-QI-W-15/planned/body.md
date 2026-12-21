### Qubes OS release

R4.4 development (qubes-vmm-xen main 9b0525d, xen 4.22.0-1), on CPUs where Xen uses FRED. R4.3 isn't affected, because Xen 4.19 has no FRED code.

### Brief summary

An attacker who controls the kernel of an unprivileged 64-bit PV domain can receive kernel and user-space page-fault addresses of dom0 and other PV domains on the same physical CPU. This breaks domain isolation. Only addresses leak, not memory contents, and only from domains that entered Xen from ring 3 on that CPU. The PV domain can be a qube switched to PV mode (not the default) or a PV stub domain. In R4.4, dom0 and stub domains run in PV mode. The precondition is Xen 4.22 with FRED in use. Xen uses FRED by default on FRED-capable AMD CPUs (Zen 6). On Intel, FRED is opt-in (`fred=1`) and Xen calls it a tech preview, so few machines use it today. I showed the leak in the Bochs emulator with FRED on an Intel CPU model: the guest received dom0 addresses with both stock Xen 4.22.0 and the R4.4 development hypervisor.

### Steps to reproduce

1. In dom0, check whether Xen uses FRED:
   ```
   sudo xl dmesg | grep 'event delivery'
   ```
   An affected setup prints `Using FRED event delivery`. Other setups print `Using IDT event delivery`.
2. Follow the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xen__x86-fred-eretu-event-leak/README.md

   It runs Xen in Bochs (commit 1a795b1c94c3, `wildcat_lake` model) with `scripts/bochs-xdom-run.sh`, `scripts/bochs-batch-xdom.sh` and `verification/scripts/run_dom0v2_matrix.sh`. The tests are XTF PV guests plus a small dom0 program: `pv-ldt-return`, `pv-ldt-return-2vcpu`, `pv-ldt-return-xdom`, `pv-fred-leak-probe` and `dom0-victim`.

### Expected behavior

The PV guest receives no page-fault addresses from other domains.

### Actual behavior

Stock Xen 4.22.0 gave the guest 12 dom0 page-fault addresses in 250,000 returns. On the R4.4 development hypervisor, 64 of 250,000 returns were non-zero. All 32 recorded values were dom0 addresses.

### Additional information

The cause is one assignment in `handle_eretu_event()` in `xen/arch/x86/traps.c`. `*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);` copies the FRED event data the wrong way. The next four lines copy from `regs` to `gregs`. I reversed that one assignment in a test build, and stock 4.22.0 then leaked nothing.

Upstream has no fix and no XSA. The same line is in staging at 4d908c5ec8, stable-4.22 at 59e7e39179 and stable-4.21 at 5304bfb157. I sent a patchless report to security@xenproject.org on 17 Dec. It was public from the start and unacknowledged as of 21 Dec.

Workaround: add `fred=0` to the Xen command line to use IDT delivery. Stock 4.22.0 then leaked no addresses in any of the four tests. On R4.4 with `fred=0`, only the one-vCPU and two-vCPU tests ran. Both passed.

All tests ran in Bochs, which calls its FRED emulation experimental. I didn't test real FRED hardware, FRED on AMD, or an installed Qubes system. I didn't test whether PV guest user space, including the device model, can reach this path.

Written with AI assistance: AI agents ran the emulator tests and checked these facts against the Xen sources, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.
