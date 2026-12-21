# XL-028 Summary

## Outcome
- **V-023-01:** `reproduced` on both `r44` (Xen 4.22.0 + Qubes patch `0605`) and `r43` (Xen 4.19.6 + Qubes patch `0606`) in live `xenlab` driver domains (`3/3` non-Valgrind runs and `3/3` Valgrind runs per tree), matching all four verifier predictions (EACCES on `/libxl/<domid>/device/none/<devid>/backend` + EINVAL on `(null)/state`, skipped hotplug `offline` leaving `nft` `allowed`/`downstream` elements behind, skipped `libxl__device_destroy` causing 10s dom0 timeouts and failed `network-detach`/`block-detach`, and synchronous `X44-0218-02` heap use-after-free in `remove_device` and `check_and_maybe_remove_guest` under Valgrind).
- **Qubes OS 4.3.2 live deployment caveat:** Tested on bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM=0). Unmodified Qubes OS 4.3.2 VM driver domains (`fedora-44-xfce`, `debian-13-xfce`, `archlinux`) are **not affected today** because `qubes-vmm-xen/.qubesbuilder` builds `xen.spec` (which carries patch `0606`/`0605`) only for `host` (`dom0`), while VM templates install distro `xen-libs` / `libxenmisc` or `qubes-vm-xen` without patch `0606`/`0605`. Also confirmed that Qubes patch `1011` disables domid reuse on both `r43` and `r44`, ruling out the domid-reuse spoofing scenario under Qubes Xen.
- **No fix was written.** All lab resources (`XL-028-r44`, `XL-028-r43`, `perf2bm` throwaway qubes and `/root/e2e/XL-028`) were removed and verified clean.

## Model record (from session transcript)
- **Session model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`). No refusal fallbacks occurred, and no subagents were spawned.
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`:**
  - Input review (`R/XV-023/VARIANTS.md`, `VERIFY.md`), `r43`/`r44` source inspection (`libxl_device.c`, `libxl_xshelp.c`, patch `0605`/`0606`, patch `1011`), and `qubes-vmm-xen` / `qubes-vmm-xen-guest` packaging inspection.
  - Bare-metal Qubes OS 4.3.2 (`perf2bm`) test script authoring and live execution (`fedora-44-xfce` and `debian-13-xfce` NetVMs, shutdown, `qvm-prefs netvm`, `qvm-block detach`, normal-use checks, and cleanup).
  - Live nested `xenlab` (`XL-028-r44` and `XL-028-r43`) driver-domain test script authoring (`setup_xenlab_drvdom.sh`, `run_v023_01.py`, `vg_v023_01.py`), 3x non-Valgrind and 3x Valgrind execution, dom0-backed and driver-domain normal-use controls, log archiving, and VM teardown.
  - Deliverable write-up (`LAB.md`, `SUMMARY.md`, `STATUS`).
