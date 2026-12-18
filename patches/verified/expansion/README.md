# Expansion to 204 repositories: verified patches (9 December 2026)

This folder holds the patches from the expansion of the audit on 9 December 2026, from 124 to [204 synced Qubes OS, QubesOS-contrib, Whonix 18, Kicksecure and Mirage firewall repositories](../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json), plus the top community repositories. It has 76 patch files in eight subfolders. Two model families reviewed each patch. See the [expansion ledger](../../../verification/verified-patches/expansion/README.md).

In each subfolder, check the manifest with `sha256sum -c --strict SHA256SUMS.txt`. The patches apply with `git am --whitespace=error` on the base commits recorded in [`upstream-refs-2026-12-09-204repos.json`](../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json).

## The subfolders

### Mirage firewall and QubesOS-contrib packages

[`e3-contrib-mirage/`](e3-contrib-mirage/README.md) has 10 patch files. Scope: 14 repositories: `mirage/qubes-mirage-firewall` + 13 opt-in `QubesOS-contrib` packages (`qubes-app-split-git`, `qubes-tunnel`, `qubes-core-admin-addon-bridge-device`, `qubes-desktop-linux-i3-gaps`, `qubes-remote-desktop`, `qubes-qmenu`, `qubes-qvm-screenshot-tool`, `qubes-app-split-browser`, `securedrop-workstation-keyring`, + 3 `CLEAN`: `qubes-rofi`, `qubes-polybar`, `qubes-contrib-configs` & 1 withdrawn cosmetic diff: `qubes-core-agent-linux-addon-bridge-device`)

Advisory and ledger: [`57-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Extra QubesOS repositories

[`e4-qubes-extra/`](e4-qubes-extra/README.md) has 12 patch files. Scope: 15 `QubesOS` community template builder, `qubes-builderv2` / `qubes-builderv2-github`, WIP Rust/C (`virtgpu-host`, `gui-rust`, `pecheck`), `vchan-socket`, `qvm-create-windows-qube`, and legacy repositories (12 patched, 3 clean across 1,476 files)

Advisory and ledger: [`53-HIGH-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md), [WORKAROUNDS.md §20](../../../advisories/WORKAROUNDS.md#20-opt-in-qubes-archlinux-templatevm-shipped-pacman-master-secret-key-self-check--keyring-rotation), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Whonix and Kicksecure privilege separation, updater and browser

[`e1-whonix-priv-browser/`](e1-whonix-priv-browser/README.md) has 7 patch files. Scope: 14 Whonix 18 & Kicksecure privilege-separation, updater, and browser repositories (`setup-wizard-dist`, `tor-control-panel`, `tb-starter`, `tb-updater`, `open-link-confirmation`, `bindp`, `msgcollector`; 7 patched, 7 clean across 511 tracked files)

Advisory and ledger: [`51-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Whonix and Kicksecure AppArmor, gateway and system

[`e2-whonix-net-system/`](e2-whonix-net-system/README.md) has 15 patch files. Scope: 38 Whonix 18 & Kicksecure AppArmor, gateway, daemon, build, and system repositories (`apparmor-profile-dist`, `live-config-dist`, `hardened-kernel`, `corridor`, `kloak`, `usability-misc`, `swap-file-creator`, `damngpl`, plus 7 build/reliability fixes; 15 patched, 23 clean incl. withdrawn `apparmor-profile-torbrowser` across 1,262 files)

Advisory and ledger: [`52-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Windows GUI agent

[`v3-windows-gui/`](v3-windows-gui/README.md) has 1 patch file. Scope: `qubes-gui-agent-windows` (`v4.2.3` `e32cf3a072`, stacks in either order with `s7`). It fixes `GW-1`, a heap over-read of `context->GrantRefs` in the guest when the resolution shrinks.

Advisory and ledger: [`40-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Top community projects

[`c1-top-community/`](c1-top-community/README.md) has 8 patch files. Scope: Top 9 Qubes community repositories + 2 active Codeberg dev branches (`codeberg.org/tasket/wyng-backup` `main` `v0.8.1` & `09alpha`, `codeberg.org/tasket/wyng-util-qubes` `main` `09beta` & `10alpha`, `maqp/tfc` 1,328 stars, `Qubes-Community/Contents` 261 stars, `freedomofpress/securedrop-workstation` 189 stars, `securedrop-client` 59 stars, + 3 `CLEAN` tombstones; 1,219 tracked files)

Advisory and ledger: [`55-HIGH-COMMUNITY`](../../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md), [WORKAROUNDS.md §22](../../../advisories/WORKAROUNDS.md#22-third-party-wyng-encrypted-backups-wyng-backup--wyng-util-qubes-plaintext-archive-swap-self-check), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Community VPN qubes, mirage-qubes, VM hardening and NixOS

[`c2-community-vpn-mirage-hardening/`](c2-community-vpn-mirage-hardening/README.md) has 11 patch files. Scope: 11 popular third-party Qubes community repositories (`tasket/Qubes-vpn-support` 133 stars, `Rudd-O/qubes-network-server` 124 stars, `tasket/Qubes-VM-hardening` 80 stars, `mirage/mirage-qubes` 67 stars, `CertainLach/nixos-qubes` 61 stars, `a-barinov/liteqube` 60 stars, `Rudd-O/qubes-vpn` 59 stars, `evq/qubes-nixos-template` 40 stars, `reynir/qubes-mirage-ssh-agent` 25 stars, `hkbakke/qubes-wireguard` 21 stars, `TommyTran732/QubesOS-Scripts` 17 stars; 611 tracked files; [34-repo community manifest](../../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json))

Advisory and ledger: [`54-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

### Community Salt, Ansible and split qrexec tools

[`c3-community-salt-split-tools/`](c3-community-salt-split-tools/README.md) has 12 patch files. Scope: 14 popular third-party Qubes community Salt/Ansible & split-`qrexec` repositories (`Rudd-O/ansible-qubes` 63 stars, `ben-grande/qusal` 51 stars, `Rudd-O/qubes-pass` 51 stars, `qubes-url-redirector` 37 stars, `qubes-shared-folders` 34 stars, `unman/shaker` 33 stars, `3hhh/qcrypt` 24 stars, `qubes-keepass` 18 stars, `qubes-screenshooter` 18 stars, `git-remote-qubes` 17 stars, `qubes-sync` 16 stars, `kushaldas/qubes_ansible` 14 stars, + 2 `CLEAN`: `henn/qubes-app-split-ssh` 43 stars & `rustybird/qubes-split-dm-crypt` 32 stars; 1,869 tracked files)

Advisory and ledger: [`56-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md), [Expansion ledger](../../../verification/verified-patches/expansion/README.md).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
