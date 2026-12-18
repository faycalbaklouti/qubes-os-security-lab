# Community VPN qubes, mirage-qubes, VM hardening and NixOS: verified patches (C2)

This folder has 11 patch files for popular third-party Qubes community projects. All 11 fall below the Qubes security bulletin threshold, as described in [`54-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md) in `02-outside-threat-model-worth-fixing`, with 0 QSBs ([coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/c2-community-vpn-mirage-hardening-coverage.md)). Tests used containers, network namespace models and builds only, with no live Qubes VM.

All 11 apply cleanly with `git am --whitespace=error` onto their upstream `HEAD` commits of 9 December 2026 in [`community-repos-2026-12-09-34repos.json`](../../../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json). Each patch has a deterministic test that fails before the fix and passes after. The tests used Linux network and mount namespaces loaded with pristine Qubes OS 4.3 `qubes-ipv4.nft` and `qubes-ipv6.nft`, OpenVPN 2.6.14 to 2.7.10 (with kernel DCO), kernel WireGuard, OCaml 5.5.2 `dune` builds with `-Werror` and `qubes-mirage-firewall` `qubes-firewall.xen` builds, and real `ext4` loopback boot tests.

<details>
<summary>Review records</summary>

Both reviewers passed every patch in round 3: [`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-c2-community-vpn-mirage-hardening-review.md) and [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-c2-community-vpn-mirage-hardening-review.md).

</details>

## The patches

### tasket/Qubes-vpn-support

Patch [`tasket__Qubes-vpn-support.patch`](tasket__Qubes-vpn-support.patch) for `tasket/Qubes-vpn-support` (133 stars) @ `c1012e0550`.

Ports Qubes 4.0 `iptables` scripts to Qubes 4.3 `nftables` (closing the early-boot cleartext window on nft-only templates without `iptables`; templates with `iptables-nft` already failed closed), supports OpenVPN 2.7 kernel DCO (`ct state established`) and deduplicated WireGuard `FwMark 51820` (`0x0*ca6c`), preserves `setenv vpn_dns` / `FORWARD_COMPATIBLE`, and applies best-effort quote/BOM/inline-PEM-aware `filter_opts` (`0` cleartext packets across 35 runs).

### Rudd-O/qubes-network-server

Patch [`Rudd-O__qubes-network-server.patch`](Rudd-O__qubes-network-server.patch) for `Rudd-O/qubes-network-server` (124 stars) @ `4ca06ceae5`.

Defensive tidying (`vm.connected_vms` attribute typo, `ipaddress` canonicalization, missing-table/anchor guards, and skipping `'default'` in `setup_proxy_arp_ndp`; no security impact demonstrated on stock R4.3).

### tasket/Qubes-VM-hardening

Patch [`tasket__Qubes-VM-hardening.patch`](tasket__Qubes-VM-hardening.patch) for `tasket/Qubes-VM-hardening` (80 stars) @ `b85fac0282`.

Guards `/rw/vm-boot-protect` and default-deployment paths via `set_aside_symlinks` + `check_no_symlinks` (preventing rootfs symlink escapes while allowing README-style deployed `.bashrc` + symlinked user `~/.bashrc -> dotfiles/bashrc` to boot with `/rw` `root:root 0755` intact), clears `chattr +i` on `$rw`/`$rw/config` before quarantine, and restores whitelisted leaf symlinks (`90_tunnel-restrict`).

### mirage/mirage-qubes

Patch [`mirage__mirage-qubes.patch`](mirage__mirage-qubes.patch) for `mirage/mirage-qubes` (67 stars) @ `9196ab92f6`.

Bounds Qrexec (`66560` B), QubesDB (`3072` B), and GUI (`262144` B) frames; fixes `Flow.read_line` (`i + 1`); uses `Lwt.try_bind` in `RExec.start_connection` (single callback run); validates `RExec.exec` `connect_port` inside `Lwt.finalize`; decodes `MSG_CLIPBOARD_DATA` raw payload under GUI `1.2` (`1.1` fallback); and aligns 6 GUI wire encoders with `qubes-gui-protocol.h` (OCaml 5.5.2 `-Werror` + `qubes-firewall.xen` build clean).

Opened by this audit: [mirage/mirage-qubes#84](https://github.com/mirage/mirage-qubes/pull/84) (pull request, open), [mirage/mirage-qubes#83](https://github.com/mirage/mirage-qubes/issues/83) (issue, open), [mirage/mirage-qubes#85](https://github.com/mirage/mirage-qubes/issues/85) (issue, open).

### CertainLach/nixos-qubes

Patch [`CertainLach__nixos-qubes.patch`](CertainLach__nixos-qubes.patch) for `CertainLach/nixos-qubes` (61 stars) @ `d50ecf2185`.

Accepts `qubes.GetDate+nanoseconds` (`LC_ALL=C`) from `qvm-sync-clock`, validates kernel names, hardens HTTPS installer scripts with `EXIT` traps, and fixes KDE `.desktop` `Exec=`.

### a-barinov/liteqube

Patch [`a-barinov__liteqube.patch`](a-barinov__liteqube.patch) for `a-barinov/liteqube` (60 stars) @ `fece3c92d5`.

Replaces `eval $(blkid ...)` with `blkid -o value -s` across 4 USB/storage scripts, blocks `..` in `TorSetAP`, adds idempotent early-boot `rc.local` & `ovpn_start` `eth0` `FORWARD` kill-switch rules (`9 -> 0` boot cleartext packets in model), fixes `--user user` `auth.txt` reconnect permissions & R4.3 `dnat-dns` flush (4.1-era project; dom0 qrexec shell/Lua & Zip-Slip claims refuted and withdrawn).

### Rudd-O/qubes-vpn

Patch [`Rudd-O__qubes-vpn.patch`](Rudd-O__qubes-vpn.patch) for `Rudd-O/qubes-vpn` (59 stars) @ `843fe1f295`.

Blocks downstream IPv6 cleartext forwarding when IPv6 is enabled (`table inet qubes-vpn-forwarding` + IPv6 table 78 blackhole), replaces table-78 blackhole routes atomically (`0 / 3,981,357` leaked datagrams in flood race), adds `/usr/sbin` to `PATH` for Fedora 41 `nft`, supports OpenVPN 2.6/2.7 `tun_mtu` & DCO, and updates R4.3 `dnat-dns` from `/qubes-netvm-primary-dns`.

### evq/qubes-nixos-template

Patch [`evq__qubes-nixos-template.patch`](evq__qubes-nixos-template.patch) for `evq/qubes-nixos-template` (40 stars) @ `ae2692c333`.

Binds `services.openssh` to `127.0.0.1:22` with `openFirewall = lib.mkDefault false` (compatible with `socat` qrexec), escapes update flags via `lib.escapeShellArgs`, and adds `nosuid,nodev` on `/usr/local`.

### reynir/qubes-mirage-ssh-agent

Patch [`reynir__qubes-mirage-ssh-agent.patch`](reynir__qubes-mirage-ssh-agent.patch) for `reynir/qubes-mirage-ssh-agent` (25 stars) @ `d25eb2a709`.

Enforces 256 KiB per-request buffer cap, clean exit `1` on short qrexec commands, and defensive `Privkey.Blob` rejection in `Agent.handler`.

Opened by this audit: [reynir/qubes-mirage-ssh-agent#20](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20) (pull request, open), [reynir/qubes-mirage-ssh-agent#19](https://github.com/reynir/qubes-mirage-ssh-agent/issues/19) (issue, open).

### hkbakke/qubes-wireguard

Patch [`hkbakke__qubes-wireguard.patch`](hkbakke__qubes-wireguard.patch) for `hkbakke/qubes-wireguard` (21 stars) @ `240ebdca00`.

Rule hygiene & future-proofing: scopes `ct state related,established` to `iifname "wg*" oifname "vif*"` and splits `ip`/`ip6` `nft` transactions (`0` cleartext packets on stock R4.3).

### TommyTran732/QubesOS-Scripts

Patch [`TommyTran732__QubesOS-Scripts.patch`](TommyTran732__QubesOS-Scripts.patch) for `TommyTran732/QubesOS-Scripts` (17 stars) @ `b363084b28`.

Adds `curl --fail --proto '=https'` across all 17 scripts (preventing HTTP 404 HTML bodies from overwriting configs), fixes `0600` permissions under `umask 077` & HTTP CONNECT proxy scheme, and scopes `dom0.sh` `/--pcr/` `sed`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
