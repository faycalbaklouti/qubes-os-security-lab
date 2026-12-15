# Internal Build Verification Specification (For Fable 5.2 Implementation Lane)

> **Model rule note:** This session completed on Gemini (`gemini-4-neon` / `gemini-4-carbon`). Per workspace rules, Gemini writes internal analysis and verification artifacts only — never submitted patches or public/user-facing prose. If maintainers or the orchestrator choose to open an update PR on `QubesOS/qubes-vmm-xen-stubdom-linux`, a Fable 5.2 implementation lane should author the commit cleanly from the verified parameters below.

## Verified `release4.3` (`45b6b8687b08`) changes tested end-to-end on nested `u31` and bare-metal `perf3bm` (`KSM=0`)

1. `Makefile.vars`:
   - `LINUX_VERSION := 6.6.44` -> `LINUX_VERSION := 6.6.164`
2. `.qubesbuilder`:
   - Update Linux tarball URL and `.tar.sign` URL from `linux-6.6.44.tar.xz` to `linux-6.6.164.tar.xz` (and add current `linux-6.6.164.tar.xz` SHA-512 under `checksums/`).
3. `rpm_spec/xen-hvm-stubdom-linux.spec.in`:
   - `%define LINUX_VERSION 6.6.44` -> `%define LINUX_VERSION 6.6.164`
4. `linux/config/05-base` (**mandatory for `>= 6.6.64`** due to `XSA-482` / `1879319d79f8` backport):
   - `CONFIG_CMDLINE="clocksource=tsc"` -> `CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"`
   - Optional Kconfig hardening modernization (currently silently dropped by `merge_config.sh -n` on both `release4.3` and `main`, see `EXP-U24-ver`): replace renamed `CONFIG_CC_STACKPROTECTOR_STRONG=y` / `CONFIG_RETPOLINE=y` with `CONFIG_STACKPROTECTOR=y`, `CONFIG_STACKPROTECTOR_STRONG=y`, `CONFIG_CPU_MITIGATIONS=y`, `CONFIG_MITIGATION_RETPOLINE=y`.

## Verified `main` (`33cfacfd50a1`, `Linux 6.18.62`) gap

- `Linux 6.18.62` on `main` already includes `CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"` and `CVE-2026-31607` (`usbip_pack_ret_submit`), `XSA-522`, `CVE-2026-99057`, and `XSA-465`, **but still lacks** `052a62de6e46` / upstream `d3ff07f5acc5` (`CVE-2026-99805`, `VLAN_MAX_DEPTH = 8` on priority VLAN untagging) and `24c33bbd11c6` / upstream `b10c986f1769` (`CVE-2026-143522`, `SKB_MAX_RX_HEADROOM = U16_MAX / 2`), confirmed live on `u31` (`evidence/logs/k61862-probe-u31.log`). Bumping `main` `LINUX_VERSION` from `6.18.62` to `>= 6.18.64` closes both.
