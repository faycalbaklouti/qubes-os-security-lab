# Independent Adversarial Verification: Nio692001/qubes-bsd-guests openbsd-drop1

Release verified: `https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1` (git commit `2394eb61fc8e`, `gh-pages` commit `5ed557eb`, RPM `qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, SHA-256 `5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2`, `root.img` SHA-256 `e5f351175cbcbf4deb367230a68db8b9a3bfcd712a23c59246c325915bda2fb5`). Verified 14 Dec 2026.

## Environments and versions

1. **Static & binary verification:** downloaded release RPM, GPG key (`68A2907FEDF3499F11AC01172B878FCC2AE93423`, signing subkey `983BF3F363E1F669CF4A3BB3194A4118655619FB`), `SHA256SUMS.asc`, `repomd.xml.asc`, and official OpenBSD 8.0 signed errata and `syspatch80-*.tgz` archives; inspected UFS2 `root.img` and disassembled shipped binaries with `objdump`.
2. **Bare-metal Qubes OS 4.3.2 (`logs/04-live-baremetal.log`):** real Xen `4.19.6-7.fc41`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `KSM=0` (off), stock `default_qrexec_timeout=60`, `check_updates_vm=True`, no internet for qubes.
3. **Nested Qubes OS 4.3.2 (`logs/03-live-dom0-syspatch.log`, `logs/05-live-dom0-syspatch-full.log`):** Xen `4.19.6-7.fc41`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `KSM` on at L0, online updates proxy through `sys-firewall`.

Role-name mapping applied to public logs in `logs/`: shared-host throwaway qube names were mapped consistently to `openbsd-8` (template), `obsd-test` / `obsd-test-2` (OpenBSD AppVMs), `obsd-net` (OpenBSD NetVM), `linux-test` (Linux AppVM), and `net-test` (Linux NetVM); internal host names were replaced with `dom0-baremetal` / `audit-host`.

## Before / After summary (U54-01 base errata & static GUI helpers)

| Artifact / Check | Before (`openbsd-drop1` as shipped) | After `qubes.InstallUpdatesGUI` | Notes |
|---|---|---|---|
| `syspatch -l` / `syspatch -c` | `0` installed / `35` missing (`001_ppp`..`035_pfafto`) | `35` installed / `0` missing | 9 userland errata missing (7 security) |
| `/usr/lib/libc.so.104.0` (`unpack_dname`) | `cmp $0x402,%r8` (`MAXDNAME`, unpatched 015) | Updated via `syspatch80-015_libcasr` (`cmp $0x100,%r8`) | Verified by `objdump` against signed syspatch |
| `/usr/lib/libz.so.7.2` | `2e31a936...` (unpatched 011 `inflate`/`inflateSync`) | `4ec3a37d...` (matches `syspatch80-011_zlib`) | Patched by `syspatch` |
| `/usr/X11R6/lib/libXpm.so.10.0` & `Xorg` | `3a790418...`, `dc8edd6c...` (unpatched 007/010) | `5f74302e...`, `26866ef0...` (match signed syspatches) | Patched by `syspatch` |
| `/usr/local/libexec/qubes/qubes-img-rgba` | `ec53fe3e...` (static; embeds unpatched 011/007/015) | `ec53fe3e...` (unchanged) | Live handler of `qubes.GetImageRGBA`; `syspatch` cannot update it |
| `/usr/local/libexec/qubes/qubes-set-monitor-layout` | `ff659b9c...` (static; embeds unpatched 007/015) | `ff659b9c...` (unchanged) | `syspatch` cannot update it |

## Additional verifier findings beyond initial audit

- **Static GUI helpers confirmed unpatched:** disassembly settled the initial audit's open question (`02-binary-and-kernel-disas.log`).
- **`reorder_kernel` boot race on updates (`03-live-dom0-syspatch.log`):** running `qubes.InstallUpdatesGUI` immediately after template boot fails with `rc=24` (`syspatch: cannot apply patches while reorder_kernel is running`); waiting for `reorder_kernel` lets the update finish cleanly (`05-live-dom0-syspatch-full.log`, `rc=0`, `113 s`).
- **Bare-metal install timing (`04-live-baremetal.log`):** with stock `default_qrexec_timeout=60` on bare metal (`KSM=0`), `openbsd-8` boots in `25 s`, so `qvm-template install` keeps `qrexec=1` (qualifying the start-timeout `qrexec` drop as slow-host / nested-VM only), while still printing `qubes.PostInstall service failed`.
- **`qvhci(4)` `bsd.xen` disassembly (`02-binary-and-kernel-disas.log`):** `timeout_set` runs `qvhci_timeout` directly inside `Xsoftclock` (`IPL_SOFTCLOCK=1`, no `TIMEOUT_PROC`), reachable synchronously from `spllower()` (`splx(s)`) in `qvhciwrite` (and `qvhciread`). Because `GENERIC.MP` is compiled with `DIAGNOSTIC`, `TAILQ_REMOVE` poisons `tqe_next`/`tqe_prev` to `-1`, so a second `qvhci_complete()` dereferences `0x10f` (immediate kernel page-fault panic) rather than safely reaching `usb_transfer_complete()` as the initial note claimed. Still unreproduced live and non-security (`bug:low`).
- **`qubes-firewall-pf` IPv6 gap:** `apply_rules` returns early on `is_ip6(source)`, so client IPv6 forwarding fails closed under `fw=agent` despite `qubes-xnb-net` v5/v6 IPv6 support.
- **Audio agent (`sio_qubes.c`) reviewed clean;** latent note on `qubes-preadopt` (inactive in drop 1 because `pkg-repo.conf` has `url=` empty) parsing `+CONTENTS` before `pkg_add` verifies signify signatures.

## Files in this proof folder

- `logs/01-independent-static.log` — GPG, `SHA256SUMS.asc`, `repomd.xml.asc`, RPM signature, and `root.img` hash verification.
- `logs/02-binary-and-kernel-disas.log` — `objdump` disassembly of `libc.so.104.0`, `libz.so.7.2`, `libXpm.so.10.0`, `qubes-img-rgba`, `qubes-set-monitor-layout`, `bsd.xen` (`qvhci*`, `softclock*`, `spllower`), and git-vs-image diffs.
- `logs/03-live-dom0-syspatch.log` — nested Qubes OS 4.3.2 template run showing `syspatch -c` (35 errata) and boot-time `reorder_kernel` failure (`rc=24`).
- `logs/04-live-baremetal.log` — bare-metal Qubes OS 4.3.2 (`KSM=0`, stock 60 s timeout) live verification of install, boot, `qubes-update-check`, `sshd`/`pf`/shared host keys, `qvm-copy`/`qubes-user-doas`, `qubes.Filecopy`, `qubes.GetImageRGBA`, and OpenBSD NetVM role.
- `logs/05-live-dom0-syspatch-full.log` — nested Qubes OS 4.3.2 full `qubes.InstallUpdatesGUI` run (`0 -> 35` patches, shared libs updated, static GUI helpers unchanged).
