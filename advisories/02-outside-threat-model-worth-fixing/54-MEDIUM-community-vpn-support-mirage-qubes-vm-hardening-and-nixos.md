# Community VPN packages can forward traffic in cleartext, plus fixes for `mirage-qubes`, `Qubes-VM-hardening` and NixOS templates (11 third-party patches)

Three popular community VPN packages for Qubes OS can forward the traffic of downstream qubes in cleartext in some setups. `Rudd-O/qubes-vpn` does so when IPv6 is enabled, `Qubes-vpn-support` during boot on templates without `iptables`, and `liteqube` before the VPN connects and after it stops. This was shown in network-namespace and container models, not on a live Qubes system. If you use one, check [The three VPN leaks](#the-three-vpn-leaks) and apply the matching patch.

These aren't security vulnerabilities under the Qubes OS threat model. All 11 repositories are third-party community projects that Qubes OS doesn't ship, and the VPN leaks are failures of those tools to keep traffic in the tunnel, shown only in models. They are still worth fixing, because people install these packages to prevent exactly this kind of leak.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale |
| Threat model | Outside: third-party community repositories, not Qubes OS packages |
| Shown by | Linux network and mount namespaces and containers with the Qubes OS 4.3 rule files. Not on a live Qubes system. |
| Fix | 11 patches in this repository |
| Upstream | Not reported |
| Workaround | Apply the patch for your VPN package, or see the [community VPN guide pages](../03-community-vpn-guides-leaks/README.md) |

## The three VPN leaks

These three are also listed in [`advisories/03-community-vpn-guides-leaks/`](../03-community-vpn-guides-leaks/README.md), as model traces and not as live Qubes `tcpdump` captures.

`Rudd-O/qubes-vpn`: downstream IPv6 packets leave `eth0` in cleartext during boot, while the VPN is up and after it stops, but only when IPv6 is explicitly enabled on the qube. IPv6 is off by default in Qubes OS. Unpatched, the IPv4 tunnel setup also fails under OpenVPN 2.6 and 2.7, because OpenVPN no longer exports `link_mtu`.

`tasket/Qubes-vpn-support`: on templates that have nftables but no `iptables`, such as minimal Debian 13, `proxy-firewall-restrict` fails with `iptables: not found` and leaves forwarding open during boot. It stays open until `qubes-vpn-handler.service` finishes its first failed `--check-firewall` start, whose `ExecStopPost` sets `ip_forward=0`, or longer if the handler service never runs. Upstream documents Qubes 4.0. Templates with `iptables-nft`, such as Fedora 44, fail closed (0 cleartext packets) before and after the patch.

`a-barinov/liteqube` (`core-vpn`): upstream `liteqube-vpn` and `rc.local` install no `FORWARD` drop rule on `eth0` as a kill switch. So downstream traffic goes out in cleartext before OpenVPN connects and after the OpenVPN client exits, and IPv6 too when it is enabled. The upstream README says `liteqube` targets Qubes 4.1 (`debian-11-minimal`) and isn't updated for Qubes 4.2 or later.

Not leaks: `hkbakke/qubes-wireguard` sent 0 cleartext packets on a stock Qubes 4.3 ruleset. The first-round claim that `Rudd-O/qubes-vpn` sends DNS to the ISP is refuted ([Corrections](#corrections)).

## The 11 patches

The patches are in [`patches/verified/expansion/c2-community-vpn-mirage-hardening/`](../../patches/verified/expansion/c2-community-vpn-mirage-hardening/README.md), with `SHA256SUMS.txt`. All apply with `git am --whitespace=error`.

| Repository | What the patch fixes |
|---|---|
| `Qubes-VM-hardening` (tasket) | `vm-boot-protect.sh` could write `/rw` files onto the live root filesystem, or leave `rc.local` in `/rw/config` active across a reboot, when root in an earlier session had planted symlinks or set `chattr +i` |
| `qubes-vpn` (Rudd-O) | The IPv6 leak above, and the OpenVPN 2.6 and 2.7 tunnel setup |
| `Qubes-vpn-support` (tasket) | The boot window above, plus connecting on Qubes 4.3 at all |
| `mirage-qubes` (mirage) | Bounds on Qrexec, QubesDB and GUI frames, clipboard decoding and several protocol fixes |
| `liteqube` (a-barinov) | The missing kill switch above, plus `eval`, path and permission fixes |
| `nixos-qubes` (CertainLach) | `qubes.GetDate` support, kernel reconciler bugs and HTTPS-only installers |
| `qubes-nixos-template` (evq) | SSH bound to localhost, quoting and mount options |
| `qubes-wireguard` (hkbakke) | Rule hygiene for conntrack scoping and the IPv6 transaction |
| `qubes-mirage-ssh-agent` (reynir) | A per-message buffer cap and clean handling of short commands |
| `qubes-network-server` (Rudd-O) | Code clean-up: a typo, IPv6 address parsing and missing-table guards |
| `QubesOS-Scripts` (TommyTran732) | A branch URL and the scope of a `sed` edit |

<details>
<summary>What the three patches updated in round 3 change, and how they were tested</summary>

`tasket__Qubes-VM-hardening.patch` (`80*`): it calls `set_aside_symlinks` and then `check_no_symlinks` on the destination paths of the default deployment (`$defdir/$vmset/rw/...`), as well as on the protected startup paths. A qube with a deployed default `.bashrc` and a symlinked user `~/.bashrc -> dotfiles/bashrc` then boots normally (`rc=0`), with the deployed `.bashrc` installed and immutable, the user's `~/dotfiles/bashrc` untouched, and `.bashrc.vm-boot-protect-symlink` kept. That fixes the round-2 problem V1, which moved the private volume. It copies the top-level entries of `$defdir/$vmset/rw` (`find . -mindepth 1 -maxdepth 1 -exec cp -af -t "$rw" -- {} +`) instead of `rw/.`, so `/rw` keeps `root:root 0755` even when the defaults directory has another owner or mode (V2). It uses `chattr -f -i` without `-d` to clear immutable flags on `$rw`, `$rwbak` and `$rw/$subdir`. It aborts and fails closed (`RELOCATE`) if a symlink inside a locked directory can't be cleared or any quarantine `mv` or `rm` fails. It restores whitelisted leaf symlinks such as `90_tunnel-restrict`. A known upstream design limit stays: `~/.config` itself can still be renamed by the user. Tested on real `ext4` loop images on Fedora 44 and Debian 13, before, with round 2 and with round 3 (`verify-carbon-c2-r3/logs/r3-vmhardening-ext4.log`). The cases were the deployed `.bashrc` with a symlinked user `.bashrc`, the owner and mode of `/rw` with a `user:user 0775` defaults directory, the quarantine of a `chattr +i` `/rw/config`, and 3 hostile destination symlinks (`~/.bashrc -> /etc/host-secret-target`, `~/.config/app -> /etc` with a non-empty blocker directory, and a symlink that can't be removed inside a `chattr +i` directory). `0` loop devices leaked (`HOST_LOOP_LEAK_DELTA=0`).

`Rudd-O__qubes-vpn.patch` (`59*`): it exports `PATH="@SBINDIR@:@BINDIR@:/usr/sbin:/usr/bin:/sbin:/bin"` at the top of `qubes-vpn-interface-control`. OpenVPN `--up` and `--down` scripts then find `/usr/sbin/nft` on Fedora 41 and older. This fixes the round-2 problem P1, where the patch failed closed on Fedora 41 because the default `PATH` of bash lacks `/usr/sbin`. The patch keeps `table inet qubes-vpn-forwarding`, the IPv6 table 78 `blackhole`, the race-free replacement of the `blackhole` route (`0` leaked datagrams), updates of `dnat-dns` from `/qubes-netvm-primary-dns`, the `tun_mtu` fallback for OpenVPN 2.6 and 2.7, and the removal of `eval`. Tested in container and namespace models (`verify-carbon-c2-r3/logs/r3-ruddo-*.log`): on Fedora 41 (OpenVPN 2.6.14 with `/usr/sbin/nft`, `IPV6=1`), round 2 fails closed and round 3 is active, with TCP, UDP and DNS forwarded over `tun0` and 0 cleartext packets in all 4 states. On Fedora 44 (OpenVPN 2.7.10 with kernel DCO, `IPV6=1`, `NOIPT=1`) it is active with 0 cleartext packets in all 4 states. A flood test of the old policy-routing `blackhole` race leaked `0 / 3,981,357` datagrams across `461` `blackhole` calls.

`tasket__Qubes-vpn-support.patch` (`133*`): it deduplicates the check for the WireGuard `nft` mark rule (`grep -Eq "mark 0x0*ca6c"`), so restarts keep a single rule in `inet qubes-vpn-restrict output` (T1). It uses `[[]Interface[]]` in `sed`, which avoids an unknown-escape warning from systemd (T2). `10_wg.conf.example` documents that profiles with a custom `FwMark` other than `51820` (`0xca6c`) fail closed unless `0xca6c` in the firewall rule is changed to match (T3). The best-effort `awk` parser `filter_opts` strips UTF-8 BOMs, ends inline blocks where OpenVPN ends them (`index(line, "</" in_block ">") == 1`), judges `setenv opt <directive>` by `<directive>`, and keeps `setenv` for `vpn_dns`, `CLIENT_CERT`, `FORWARD_COMPATIBLE` and `PUSH_PEER_INFO` while it strips other `setenv` lines (T4, T5). Tested (`verify-carbon-c2-r3/logs/r3-tasket-*.log`) on Fedora 44 with OpenVPN 2.7.10 DCO, an inline PEM, `setenv FORWARD_COMPATIBLE 1`, `some-future-option 1` and `setenv vpn_dns '9.9.9.9'`, plus kernel WireGuard across 4 service starts and a custom `FwMark = 4660`. Also on Debian 13 with nftables only (`iptables=ABSENT`, OpenVPN 2.6.14 under `mawk` 1.3.4, plus kernel WireGuard). Results: `1` deduplicated WireGuard mark rule after 4 starts (round 2: `4`). `setenv FORWARD_COMPATIBLE 1` and `setenv vpn_dns` both kept, with DNS forwarded to `PUBLIC_9.9.9.9` (round 2 failed to start on `some-future-option`). `0` hostile hooks survived `filter_opts` under `gawk` and `mawk` (round 2: `5` in a hostile unit vector with CRLF, BOM, closing tags and `setenv opt`). The custom `FwMark = 4660` failed closed with 0 cleartext packets, and there were `0` cleartext packets at boot, up and down in every state.

</details>

<details>
<summary>The other eight patches in detail</summary>

These four are byte-identical to round 2 (`cmp -s` = 0), which both reviews passed:

- `mirage__mirage-qubes.patch` (`67*`) bounds Qrexec (`66560` B), QubesDB (`3072` B) and GUI (`262144` B) frames. It fixes `Flow.read_line` (`i + 1`), uses `Lwt.try_bind` in `RExec.start_connection` so that the callback runs once, and validates `connect_port` of `RExec.exec` inside `Lwt.finalize`. It decodes `MSG_CLIPBOARD_DATA` as raw payload bytes up to `256001` B under GUI protocol `1.2`, with delivery of `1.1` windows as a fallback, and aligns 6 GUI wire encoders with `qubes-gui-protocol.h`. All public `.mli` signatures are unchanged. In the internal `formats.ml`, which has no `.mli`, `make_msg_mfndump` now takes an `int32 list`.
- `a-barinov__liteqube.patch` (`60*`) replaces `eval $(blkid ...)` with `blkid -o value -s`, rejects `..` in `TorSetAP`, and installs idempotent `FORWARD` drop rules on `eth0` in an early-boot `rc.local` and in `ovpn_start`. It sets `0711`, `0750` and `0640` `root:user` permissions on `/run/liteqube/ovpn/auth.txt` for `--user user` `auth-nocache` reconnects, flushes `dnat-dns`, and adds `set -f` in `SignalStorage` and `IFS= read -r` in `lq-addkey`.
- `CertainLach__nixos-qubes.patch` (`61*`) supports `qubes.GetDate+nanoseconds` (`LC_ALL=C`) and `qubes.GetDate` without an argument. It fixes bugs in the kernel reconciler, makes URL installers HTTPS-only with `EXIT` traps, and fixes the mutable systemd path and the KDE `.desktop` `Exec=` line.
- `evq__qubes-nixos-template.patch` (`40*`) binds `services.openssh` to `127.0.0.1:22` with `openFirewall = lib.mkDefault false`, which works with qrexec through `socat`. It quotes update flags with `lib.escapeShellArgs` and an `EXIT` trap, adds `nosuid,nodev` on `/usr/local`, initialises `DEVICE_MAIN=""`, and fixes `update.sh`.

These four changed only their commit message. `HEAD^{tree}` is identical to rounds 1 and 2:

- `hkbakke__qubes-wireguard.patch` (`21*`, tree `08617ac785db022f8cbb70b84d18ae909fe4d08a`): the message now describes the `iifname "wg*" oifname "vif*"` conntrack scoping and the separate `ip` and `ip6` `nft` transactions as rule hygiene and future-proofing, without the first-round claims of a fail-open leak and a missing `ip6` table.
- `reynir__qubes-mirage-ssh-agent.patch` (`25*`, tree `d502ab83a51810179811b40748e6010f60ad6246`): the message states the 256 KiB buffer cap per message, clean exit code `1` on short commands, and defensive rejection of `Privkey.Blob` in `Agent.handler`, without the withdrawn wire DoS and crash claims.
- `Rudd-O__qubes-network-server.patch` (`124*`, tree `4aca3be81ae1ea1744ae33401fdb1ec9d956da0a`): the message describes defensive code clean-up only: the `vm.connected_vms` typo fix, parsing and canonical forms with `ipaddress`, guards for missing tables and anchors, and skipping `'default'` in `setup_proxy_arp_ndp`. It drops the overstated claims about shutdown clean-up, `nft` injection and `vif*` inheritance.
- `TommyTran732__QubesOS-Scripts.patch` (`17*`, tree `118d081711ad0241357f2ffd45a18f13d4778da3`): the message describes `/main/` to `/master/` in `fedora-minimal/sys-net.sh` as branch-URL normalisation, and the `/--pcr/` scoping in `dom0.sh` as protecting custom assignments that aren't PCRs. The withdrawn HTTP 404 claim is gone.

</details>

## How it was shown

Every network, firewall, OpenVPN, WireGuard, `ext4` loop-image and OCaml check on this page ran in isolated Linux network and mount namespaces and in privileged systemd and Mirage containers. They used the unmodified upstream Qubes OS 4.3 rule files (`origin/release4.3`: `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-ipv6-disabled.nft`, `qubes-antispoof.nft`), and were checked against the upstream Qubes C protocol headers `qubes-gui-protocol.h`, `qubesdb-daemon/include/qubesdb.h` and `qrexec.h`. None of these traces is a live `tcpdump` capture from Qubes OS dom0 or a qube, and they must never be labelled as one.

The audit script of rounds 1 and 2 took `qubesdb.h` from a local branch of the lab that omits the explicit 3-byte padding field. Struct size and field offsets are the same, and a check against the unmodified upstream `origin/release4.3` and `origin/main` headers produced identical wire frames.

The 11 repositories were picked from popular Qubes community projects, from 133 down to 17 GitHub stars, with 611 tracked files ([manifest of the 34 community repositories](../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json), [coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/c2-community-vpn-mirage-hardening-coverage.md)). The coverage matrix, the mechanical `git am`, `cmp -s` and `HEAD^{tree}` logs and the container model logs are in the audit workspace (`coverage.md`, `logs/`, `../verify-carbon-c2-r3/`), not in this repository.

## Corrections

Reviewers refuted these claims of the first round, which are withdrawn:

1. `liteqube`: shell and Lua code execution from a qube into dom0 through AwesomeWM. Every qrexec call from a qube passes through `sanitize_name()` in the dom0 `qrexec-daemon`, which replaces every byte outside `[A-Za-z0-9_.-+]` with `_` before any RPC handler runs. Shell and Lua quote injection can't be reached through qrexec. Removing `/bin/sh -c` and adding `set -f` and token whitelists stay as local hardening.
2. `liteqube`: an arbitrary file write ("Zip-Slip") through `shutil.unpack_archive`. The standard `zipfile` extraction of Python already skips `..` and leading `/` paths, and the archive comes from the user's own `core-keys` vault. Explicit validation of `zipfile` members stays as harmless hygiene.
3. `Qubes-vpn-support`: that `filter_opts` prevents root scripts or plugins from running under `--script-security 2`. `/rw/config/vpn/vpn-client.conf` is a root-owned file that the user chooses, and upstream documents `filter_opts` as a best-effort parser workaround, not a privilege boundary. The round-3 `awk` filter stays as best-effort hardening.
4. `Rudd-O/qubes-vpn`: that downstream DNS queries go to the ISP's DNS. With the Qubes 4.3 rules of a VPN qube, `qubes-setup-dnat-to-ns` maps `10.139.1.1 -> 10.139.1.1`. Reading `/qubes-netvm-gateway` instead of `/qubes-netvm-primary-dns`, and not updating `table ip qubes chain dnat-dns`, made DNS queries to the Qubes resolvers fail (`NOANSWER`) with 0 DNS packets leaving `eth0`. That is a functional bug, not a DNS leak.
5. `mirage-qubes`: that inverted length arithmetic in `decode_CLIPBOARD_DATA` (`+ 8` against `- 8`) rejected valid pastes. In `qubes-gui-protocol.h` and `gui-daemon/xside.c`, `MSG_CLIPBOARD_DATA` has no 8-byte sub-header after `struct msg_hdr`, so the round-1 `- 8` check still dropped real pastes and cut accidental byte matches. The confirmed part is that pastes under 8 bytes raised `Invalid_argument` and killed the GUI listener. Rounds 2 and 3 decode the raw body directly.
6. `qubes-mirage-ssh-agent`: a persistent denial of service across all client qubes through `Privkey.Blob`. In the real `ssh-agent` `0.4.0` and `0.5.0`, the `Privkey.Blob` wire parser consumes the rest of the frame (`take_while (fun _ -> true)`) and leaves no bytes for the mandatory comment string. So add-identity requests with unknown key types fail to parse and never reach `agent.ml`. The patch handles this only defensively in `Agent.handler`.
7. `Qubes-VM-hardening`: that the whitelist restores symlinks that escape, as a security claim. Symlinks inside whitelisted directories are restored by design, because an administrator's whitelist opts paths into persistence. Blocking whitelisted leaf symlinks broke the own `90_tunnel-restrict` VPN symlink of `tasket` in `/rw/config/qubes-firewall.d/`. Rounds 2 and 3 restore whitelisted leaf symlinks while blocking `..` traversal and symlinked parent directories.
8. `Qubes-VM-hardening`: that `configure-sudo-prompt` leaves `%qubes NOPASSWD: ALL` active. Real `sudo` applies the last matching rule, and the unpatched `configure-sudo-prompt` already appended `user ALL=(ALL) ALL` at the end of `/etc/sudoers.d/qubes`, which requires a password. Commenting out `%qubes` stays only as configuration tidiness.
9. `QubesOS-Scripts`: that the `/main/` URLs return HTTP 404. `raw.githubusercontent.com` returns HTTP 200 for them in this repository. Switching to `/master/` in `fedora-minimal/sys-net.sh` is harmless normalisation of the branch URL.
10. `QubesOS-Scripts`: that `dom0.sh` corrupts every `="` line in `/etc/anti-evil-maid.conf`. The stock file has only one such line (`SEAL=...`), and the output is identical before and after. Scoping `sed` to `/--pcr/` only protects files the user customised.

Other first-round claims were larger than the evidence, and are now stated within what was shown:

1. `qubes-wireguard` conntrack rule (`#9`): rule hygiene, not a live leak. `qubes-firewall.service` runs before `qubes-network.service`, so there is no boot race. 0 packets leak when `wg0` drops, and the `qubes-nat-accel` flowtable of Qubes 4.3 bypasses `custom-forward` for flows already offloaded.
2. `qubes-wireguard` transaction of `qubes-ipv6-disabled.nft` (`#10`): future-proofing, not a live leak. Stock Qubes 4.2 and 4.3 never load `qubes-ipv6-disabled.nft`, and `qubes-antispoof.nft` always creates `table ip6 qubes`, so stock qubes leak 0 packets unpatched.
3. `mirage-qubes` negative frame length `0xffffffff` (`#12`): on untrusted data channels of peers, `with_flow` already caught the error and closed the session with exit 255 while the unikernel kept running. On the control channel to dom0, the code before and after the patch rejects the listener promise (`Failure` instead of `Invalid_argument`).
4. `mirage-qubes` short buffers in `decode_msg_{button,motion,crossing,configure}` (`#17`): defensive API hardening, because `GUI.listen` already checks fixed frame lengths before calling the decoders.
5. `mirage-qubes` 64-byte QubesDB path without NUL (`#18`): defensive client parsing, because the dom0 `qubesdb-daemon` rejects paths of 64 bytes or more and always NUL-terminates.
6. `qubes-mirage-ssh-agent` qrexec command under 24 bytes (`#19`): clean exit-code handling, not a unikernel crash. `with_flow` of `mirage-qubes` already caught `Invalid_argument` and returned exit 255 without stopping the unikernel. The patch returns exit `1` without raising.
7. `liteqube` `SplitPassword` with `+__liteqube_internal__` and `argv` (`#27`): the broken `[ -z "${HASH}" || ${?} -ne 0 ]` syntax, which falsely reports saved passwords, is confirmed. `+__liteqube_internal__` is reachable only from qubes listed in an `ask` policy and after the user confirms, and then offers to save an empty password. The `argv` exposure stays inside dom0.
8. `liteqube` `core-keys` `SplitPasswordSave` and `SplitPasswordChecksum` (`#28`): a fix for the vault corrupting itself, not an injection across qubes. The input comes from dom0, where a single quote `'` in the user's own password broke the stored script `/home/user/password-${VM}`.
9. `qubes-network-server` typo `self.connected_vms` (`#35`): code clean-up without security relevance. `on_domain_shutdown` runs after the net qube stops and returns early at `if not netvm.is_running(): return`.
10. `qubes-network-server` missing `ip6` table, non-canonical IPv6 and missing anchor (`#36`): defensive tidying. These states aren't reached on stock Qubes 4.3, where `table ip6 qubes` is always present and dom0 validates the IP addresses of qubes.
11. `qubes-network-server` `proxy_arp` and `proxy_ndp` on `default` (`#37`): cosmetic tidying, because the Qubes `vif-route-qubes` sets `proxy_arp=1` and `proxy_ndp=1` on every `vif*` anyway.
12. `nixos-qubes` check for `..` in `check_kernel_name` (`#38`): validation of administrator configuration, because kernel names come from the declarative NixOS dom0 configuration of the administrator.
13. `nixos-qubes` edits of `oobe.nix` (`#41`): unverified static clean-up. `oobe.nix` isn't imported anywhere in the repository, and it fails `nix-instantiate --parse` before and after the patch, because of an unrelated existing `undefined variable 'package'` on line 39.

The commit messages of the patches and the summary of the audit state the same withdrawals and narrower claims.

## Code execution

A separate check asked whether any of these items gives control of the instruction pointer across a qube boundary. None does, before or after the fixes: the projects are shell and nftables VPN rules, memory-safe OCaml protocol framing, and hardening scripts inside one qube, with no native memory corruption.

<details>
<summary>Details of the code-execution check and how to reproduce it</summary>

All 11 third-party repositories are shell and `nftables` VPN rules, memory-safe OCaml 5.5 framing (`mirage-qubes`), or local hardening scripts, with `0` native memory corruption. The first-round hypothesis of shell or Lua injection from a qube into dom0 in `liteqube` is refuted and withdrawn, because `sanitize_name()` in the dom0 `qrexec-daemon` strips every byte outside `[A-Za-z0-9_.-+]` before any RPC handler runs. Both [proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`) and [the expansion proof][pc-proof] verify that. Verdict classes A2 and B, `PC_CONTROLLED = 0` before and after.

The records: [the proof][pc-proof], its [JSON verdict][pc-verdict], the [matrix of all such proofs](../../verification/pc-control-proofs/README.md) (`M1` to `M12`), and the verbatim run in [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt). To reproduce from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-18-expansion-51-56/tests/run_test.py
```

</details>

<details>
<summary>Review records</summary>

Round 3 of the two reviews gave 11 of 11 PASS. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-c2-community-vpn-mirage-hardening-review.md) withdrew the 10 refuted claims, narrowed the 13 overstated ones, passed 10 of 11 patches in round 2 and delivered tested round-3 fixups. [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-c2-community-vpn-mirage-hardening-review.md) gave 11 of 11 PASS in round 3, across Fedora 41 and 44, Debian 13, OCaml 5.5.2 with `qubes-firewall.xen`, and the `ext4` loop-image suites. The [expansion ledger](../../verification/verified-patches/expansion/README.md) lists every step. The round-3 set integrates every fixup, commit-message correction and accuracy change from both round-2 reviews (`verify-fable-c2-r2` on `anthropic/claude-fable-5-2`, `verify-carbon-c2-r2` on `gemini/gemini-4-carbon`), followed by the round-3 verification `verify-carbon-c2-r3`.

</details>

[pc-proof]: ../../verification/pc-control-proofs/proofs/lane-18-expansion-51-56.md
[pc-verdict]: ../../verification/pc-control-proofs/verdicts/lane-18-expansion-51-56.json

Models used: finding and patches not recorded, patch review and round-3 fixups by Claude Fable 5.2, verification by Gemini 4 Carbon, text by Claude Opus 5.5.
