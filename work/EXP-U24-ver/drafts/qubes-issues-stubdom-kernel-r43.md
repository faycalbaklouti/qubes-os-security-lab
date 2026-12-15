<!-- REFERENCE DRAFT ONLY - NOT ADDED TO JUDGE-QUEUE.
Reason: non-security maintenance / DoS & hardening gap ([bug:low]) found by code and package audit with no existing user report on QubesOS/qubes-issues (held in tracker per marmarek's qubes-devel steer, msg06016).
If maintainers later invite maintenance reports, use GraphQL createIssue on QubesOS/qubes-issues with repositoryId="R_kgDOAeTFYg", issueTemplate="Minor bug report (Markdown template)", issueTypeId="IT_kwDOAJvXVc4AEsbi".
Proposed title: xen-hvm-stubdom-linux: R4.3 stubdomain kernel is still 6.6.44 and drops renamed Kconfig hardening options [bug:low]
-->

### Qubes OS release

Qubes OS 4.3.2 (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, `xen-hvm-stubdom-linux-full-4.3.4-1.fc41`)

### Brief summary

On Qubes OS 4.3, `xen-hvm-stubdom-linux` still ships Linux `6.6.44` (built March 2025, `release4.3` tag `v4.3.4`), while `main` (R4.4) moved to Linux `6.18.62` in November 2026. Because an HVM qube's stubdomain connects `xen-netfront` (`eth0` on `br0`) to the qube's net qube during boot (and permanently for HVMs using an emulated NIC), that kernel misses upstream `6.6.y` `xen-netfront` and bridge/core network fixes (including DoS advisories `XSA-522` / `CVE-2026-98375`, `XSA-465` / `CVE-2024-53240`, `CVE-2026-99057`, and `CVE-2026-99805`).

In addition, `linux/config/05-base` (on both `release4.3` and `main`) uses pre-rename Kconfig symbol names (`CONFIG_CC_STACKPROTECTOR_STRONG=y`, `CONFIG_RETPOLINE=y`, `CONFIG_GCC_PLUGIN_*`) that `merge_config.sh -n /dev/null` drops without enabling `CONFIG_STACKPROTECTOR_STRONG` or `CONFIG_CPU_MITIGATIONS`.

### Steps to reproduce

1. In R4.3 dom0, inspect the shipped stubdomain kernel version and stack-protector strings:
   ```sh
   rpm -q xen-hvm-stubdom-linux
   file /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
   ```
2. Start an HVM qube attached to a net qube and inspect `xl network-list <qube>-dm` and `/var/log/xen/console/guest-<qube>-dm.log`.
3. In `qubes-vmm-xen-stubdom-linux` (`v4.3.4` or `main`), run `Makefile.stubdom`'s `merge_config.sh -n /dev/null linux/config/05-base ...` step and check the warnings and resulting `.config` for `CONFIG_STACKPROTECTOR` and `CONFIG_CPU_MITIGATIONS`.

### Expected behavior

`release4.3` tracks a current `6.6.y` (or `6.12.y`/`6.18.y`) LTS kernel with `xen-netfront` and network-stack fixes included, and `linux/config/05-base` uses the current Kconfig symbol names (`CONFIG_STACKPROTECTOR=y`, `CONFIG_STACKPROTECTOR_STRONG=y`, `CONFIG_CPU_MITIGATIONS=y`, `CONFIG_MITIGATION_RETPOLINE=y`) so those hardening options are present in the built stubdomain kernel.

### Actual behavior

`xen-hvm-stubdom-linux-4.3.4-1.fc41` boots `Linux version 6.6.44-xen-stubdom` (`#1 Mon Mar 24 14:22:43 UTC 2025`), without `CONFIG_STACKPROTECTOR` and reporting `Spectre V2 : User space: Vulnerable` and `Speculative Store Bypass: Vulnerable` on the stubdomain console. Both existing `v4.3.4` kernel patches (`0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch` and `pci_op-cleanup.patch`) still apply cleanly to `Linux 6.6.164`.

Full verification log and object-level `6.6.44..6.6.164` build check: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/11dc43e4decb5a18371393e405f1c05b8279bda1/proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit/README.md

### Additional information

`XSA-544` (QSB-129) does not affect the stubdomain kernel because `CONFIG_XEN_BACKEND` is disabled and frontends bind event channels with `dev = NULL`.

Written with AI assistance.
