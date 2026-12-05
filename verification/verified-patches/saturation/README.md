# 124-Repository Full-Saturation Coverage Ledgers & Hostile Review Reports (4 December 2026)

This directory archives the **11 exhaustive component/line-by-line coverage ledgers** covering **124/124 Qubes OS R4.3 and Whonix/Kicksecure repositories** ([`upstream-refs-2026-12-04-124repos.json`](../../maintainer-triage/upstream-refs-2026-12-04-124repos.json)) plus **16 hostile verification reports** (`claude-opus-5-5` and `gemini-4-carbon`; `claude-fable-5-2` unavailable due to upstream Bedrock outage, and Anthropic automated refusals on `S3b` v1 and `S6-09` recorded transparently per project rules).

> **5 December 2026 post-saturation & rebase update:** Nine saturation patch files across `s2-qemu-stubdom/` (`01b`, `02`), `s4-dom0-wm-gui/` (`qubes-desktop-linux-manager-main.patch`), `s6-ipc-unpacker-usb-auth/` (`split-gpg`, `split-gpg2` `mypy --strict`, `usb-proxy`), and `s8-whonix-kicksecure/` (`anon-gw-anonymizer-config` rebased onto `3:22.1-1` `d498a4a`, `qubes-whonix`, `whonix-firewall`) were refreshed in place on 5 December 2026 for strict `origin/HEAD` `git am --whitespace=error` and CI lint compliance, and **89 additional post-saturation & unified Pass-2 patches** (`322` verified patches total, `Advisories 45–50`, `Traces 39–40`) are documented in **[`../post-saturation/README.md`](../post-saturation/README.md)**.

## 1. Per-Lane 100% Repository & TCB Line-by-Line Coverage Ledgers

- [`coverage-ledgers/s1-xen-boot-coverage.md`](coverage-ledgers/s1-xen-boot-coverage.md) — Xen `4.19.6-7` core & 10 boot/firmware/Xen packaging repositories
- [`coverage-ledgers/s1b-xen-deep-subsystems-coverage.md`](coverage-ledgers/s1b-xen-deep-subsystems-coverage.md) — `74,295` lines read line-by-line across `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4`, and `libxenguest`
- [`coverage-ledgers/s2-qemu-stubdom-coverage.md`](coverage-ledgers/s2-qemu-stubdom-coverage.md) — All `1,243` compiled `qemu-system-i386` stubdomain object files + `qubes-vmm-xen-stubdom-linux` & `qubes-gui-agent-xen-hvm-stubdom`
- [`coverage-ledgers/s3a-linux-kernel-coverage.md`](coverage-ledgers/s3a-linux-kernel-coverage.md) — `qubes-linux-kernel` out-of-tree patches, `xen-pciback`, `usbip`, `dummy-backlight`, `dummy-psu`, & `zfs`
- [`coverage-ledgers/s3b-xen-drivers-line-by-line-coverage.md`](coverage-ledgers/s3b-xen-drivers-line-by-line-coverage.md) — All `33` Linux `6.18.65` Xen kernel driver files (`26,707` lines) upgraded to 100% line-by-line coverage
- [`coverage-ledgers/s4-dom0-wm-gui-coverage.md`](coverage-ledgers/s4-dom0-wm-gui-coverage.md) — All `23` `dom0` window-manager (`xfwm4`, `kde`, `i3`, `awesome`), lockscreen, X11, and GUI desktop repositories
- [`coverage-ledgers/s5a-salt-ansible-aem-coverage.md`](coverage-ledgers/s5a-salt-ansible-aem-coverage.md) — `21` `dom0` Salt, Ansible, boot/TPM/AEM, remote-support, upgrade, and installer repositories
- [`coverage-ledgers/s5b-core-admin-builder-coverage.md`](coverage-ledgers/s5b-core-admin-builder-coverage.md) — `22` `dom0` `core-admin*`, `rpm-oxide`, `fwupd`, infrastructure, and builder repositories
- [`coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md`](coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md) — All `17` inter-VM IPC, `qfile-unpacker`, `qrexec`, `usb-proxy`, `yubikey`, `u2f`, `split-gpg*`, `split-ssh`, and converter repositories (`1,349` files)
- [`coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md`](coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md) — All `5` Qubes Windows Tools repositories + all `576` files (`140,929` LoC) of `qubes-vmm-xen-windows-pvdrivers` submodules
- [`coverage-ledgers/s8-whonix-kicksecure-coverage.md`](coverage-ledgers/s8-whonix-kicksecure-coverage.md) — All `19` Whonix 18 & Kicksecure repositories (`1,545` files)

## 2. Hostile Cross-Family Verification Reports

- [`reviews/01-gemini-review-s1-xen-boot.md`](reviews/01-gemini-review-s1-xen-boot.md)
- [`reviews/02-opus-review-s2-qemu-stubdom.md`](reviews/02-opus-review-s2-qemu-stubdom.md)
- [`reviews/03-gemini-review-s3a-linux-kernel.md`](reviews/03-gemini-review-s3a-linux-kernel.md)
- [`reviews/04-opus-review-s3b-xen-drivers.md`](reviews/04-opus-review-s3b-xen-drivers.md)
- [`reviews/05-gemini-review-s3b-xen-drivers.md`](reviews/05-gemini-review-s3b-xen-drivers.md)
- [`reviews/06-opus-review-s4-dom0-wm-gui.md`](reviews/06-opus-review-s4-dom0-wm-gui.md)
- [`reviews/07-opus-review-s5a-salt-ansible.md`](reviews/07-opus-review-s5a-salt-ansible.md)
- [`reviews/08-gemini-review-aem-and-v4l2loopback.md`](reviews/08-gemini-review-aem-and-v4l2loopback.md)
- [`reviews/09-opus-review-v4l2loopback.md`](reviews/09-opus-review-v4l2loopback.md)
- [`reviews/10-opus-review-s5b-core-admin-builder.md`](reviews/10-opus-review-s5b-core-admin-builder.md)
- [`reviews/11-opus-review-s6-ipc-unpacker-usb-auth.md`](reviews/11-opus-review-s6-ipc-unpacker-usb-auth.md)
- [`reviews/12-opus-code-review-s6-nonpam.md`](reviews/12-opus-code-review-s6-nonpam.md)
- [`reviews/13-gemini-review-s6-all21.md`](reviews/13-gemini-review-s6-all21.md)
- [`reviews/14-gemini-review-s7-qwt-and-pvdrivers.md`](reviews/14-gemini-review-s7-qwt-and-pvdrivers.md)
- [`reviews/15-opus-review-s8-whonix-kicksecure.md`](reviews/15-opus-review-s8-whonix-kicksecure.md)
- [`reviews/16-opus-review-s1b-xen-15patches.md`](reviews/16-opus-review-s1b-xen-15patches.md)
