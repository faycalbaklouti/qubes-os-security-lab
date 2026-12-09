# Independent Round-3 Adversarial Sign-Off Ledger — Lane C2 (VPN ProxyVMs, MirageOS Qubes Protocol, VM Hardening & NixOS)

**Reviewer:** `gemini/gemini-4-carbon` (isolated workspace `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-c2-r3/`)  
**Target Artifact:** `/srv/qubes-lab/runs/expansion-20261209/lane-c2-round3/` (`11` patches, `patches/SHA256SUMS.txt`, `SUMMARY.md`, `coverage.md`, `logs/`)  
**Baseline Reviews Checked Against:** `/srv/qubes-lab/runs/expansion-20261209/verify-fable-c2-r2/review.md` (`+ fixups/*.r2-fixup.diff`) & `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-c2-r2/review.md`  
**Round-3 Overall Verdict:** **`11 / 11 PASS`** (`0` QSBs; all `11` in `02-outside-threat-model-worth-fixing`; `03-community-vpn-guides-leaks` cross-referenced **strictly** for the `3` verified container/netns model leaks explicitly labeled as model traces; all `10` refuted sub-claims withdrawn and all `13` downgrades enforced across both `SUMMARY.md` and every patch's commit message; `coverage.md` corrected to `611` tracked files; `0` leaked loop devices and `0` host side effects).

---

## 1. Mechanical, Byte-Identity (`cmp -s`), `HEAD^{tree}` Identity & Commit-Message Verification

All 11 repositories were freshly cloned with `git clone --no-hardlinks` from `/srv/qubes-lab/community-repos/<slug>` into `verify-carbon-c2-r3/clones-{pre,r2,r3}/<slug>`. Read-only SHA-256 verification (`logs/r2-baseline.sha256`) confirms zero modifications to `lane-c2-round2/`, `verify-fable-c2-r2/`, `verify-carbon-c2-r2/`, `community-repos/`, `repos/`, `tracker/`, or `dom0`.

- **`sha256sum -c --strict lane-c2-round3/patches/SHA256SUMS.txt`:** **`11 / 11 OK`** (`11` manifest lines for `11` `.patch` files; `logs/step1-mechanical.log`).
- **`cmp -s` byte-for-byte identity of the 4 unchanged dual-`PASS` patches against `lane-c2-round2/patches/`:** **`4 / 4 PASS` (`rc=0`)**:
  - `mirage__mirage-qubes.patch`: `r2=f14422d0f01e598a` == `r3=f14422d0f01e598a`
  - `CertainLach__nixos-qubes.patch`: `r2=c955ace55faa8dd1` == `r3=c955ace55faa8dd1`
  - `a-barinov__liteqube.patch`: `r2=824f1574879f770f` == `r3=824f1574879f770f`
  - `evq__qubes-nixos-template.patch`: `r2=f525aeb9a57a6d48` == `r3=f525aeb9a57a6d48`
- **`git rev-parse HEAD^{tree}` 100% byte-identity on the 4 commit-message-only reworded patches (`r2 == r3`):** **`4 / 4 PASS`**:
  - `hkbakke__qubes-wireguard`: `tree = 08617ac785db022f8cbb70b84d18ae909fe4d08a` (reworded strictly as rule hygiene & future-proofing; zero "fail-open leak" or missing-`ip6`-table claims)
  - `reynir__qubes-mirage-ssh-agent`: `tree = d502ab83a51810179811b40748e6010f60ad6246` (reworded to state the 256 KiB per-message buffer cap, clean exit-code `1` handling on short commands, and defensive `Privkey.Blob` handling; withdrawn wire-DoS and crash claims removed)
  - `Rudd-O__qubes-network-server`: `tree = 4aca3be81ae1ea1744ae33401fdb1ec9d956da0a` (reworded strictly as defensive code cleanup; overstated NetVM shutdown-cleanup, `nft` argument-injection, and `vif*` `proxy_arp` inheritance claims removed)
  - `TommyTran732__QubesOS-Scripts`: `tree = 118d081711ad0241357f2ffd45a18f13d4778da3` (reworded to state `/main/` -> `/master/` branch-URL normalization in `sys-net.sh` and custom-assignment protection in `dom0.sh`; withdrawn HTTP 404 claim removed)
- **Interdiff check of the 3 updated Round-3 code patches against `verify-fable-c2-r2/fixups/`:** **`3 / 3 EXACT`**:
  - `tasket__Qubes-VM-hardening` (`tree = 202a09b977bbd981631c4c1e173b4d7b486b6d2d`): exact match (`0` differing lines) to Round 2 + `tasket__Qubes-VM-hardening.r2-fixup.diff`.
  - `Rudd-O__qubes-vpn` (`tree = b3dfbe67b42acdc1b7337a699cf4e46ca9c1e09d`): exact match (`0` differing lines) to Round 2 + `Rudd-O__qubes-vpn.r2-fixup.diff`.
  - `tasket__Qubes-vpn-support` (`tree = 38cfeae15c6bde22645a785216f3fdca3ab1337e`): exact match to Round 2 + `tasket__Qubes-vpn-support.r2-fixup.diff` plus the 1-line `# Note:` comment in `10_wg.conf.example` documenting fail-closed behavior for custom `FwMark != 51820` (`0xca6c`), with `"best effort"` framing on `filter_opts` in the commit message.
- **`git am --whitespace=error`, authorship, trailers & shell syntax:** **`11 / 11 CLEAN`** (`git diff --check` clean, 1 commit per patch on exact upstream `HEAD`, `60+30+24+27+59+297+23+38+9+5+39 = 611` tracked files matching `coverage.md`, author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, single `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer, `0` `Signed-off-by`, `55 / 55` touched shell scripts pass `sh -n` / `bash -n`).

---

## 2. Round-3 `11 / 11` Final Sign-Off Ledger

| # | Slug | Stars | Round-3 Change Scope | Threat-Model Placement | Round-3 Verdict | Independent Round-3 Verification Summary |
|---:|---|---:|---|---|---|---|
| 1 | `tasket__Qubes-vpn-support` | 133 | R2 + Fable R2 polish fixup + `FwMark` doc + `"best effort"` msg | `02-outside-threat-model-worth-fixing` *(+ `03` model-trace xref)* | **PASS** | WireGuard `0x0*ca6c` rule deduplicated (`4 -> 1` after 4 starts), systemd line-29 escape warning gone, custom `FwMark=4660` fails closed (`0` cleartext), `setenv FORWARD_COMPATIBLE 1` + `setenv vpn_dns` preserved on F44 DCO & Deb13 `mawk`, `0` hostile hooks survive, `0` boot/up/down cleartext packets. |
| 2 | `Rudd-O__qubes-network-server` | 124 | Commit message only (`HEAD^{tree}` == R2) | `02-outside-threat-model-worth-fixing` | **PASS** | `HEAD^{tree}` 100% identical (`4aca3be81ae1ea17...`); all 3 downgraded claims (#35–#37) cleanly framed as defensive code cleanup. |
| 3 | `tasket__Qubes-VM-hardening` | 80 | R2 + Fable R2 `ext4` fixup (V1, V2, `chattr -f -i`) | `02-outside-threat-model-worth-fixing` | **PASS** | Real `ext4` loopback tests on F44 & Deb13: deployed `.bashrc` + symlinked user `.bashrc -> dotfiles/bashrc` boots (`rc=0`, dotfiles intact), `/rw` stays `root:root:755` (`r2`: `user:user:775`), `chattr +i` `/rw/config` quarantined, all 3 hostile destination symlink escapes blocked, `0` leaked loop devices. |
| 4 | `mirage__mirage-qubes` | 67 | Byte-identical to R2 (`cmp -s` = 0) | `02-outside-threat-model-worth-fixing` | **PASS** | Byte-identical (`f14422d0f01e598a`); Round-2 dual `PASS` (OCaml 5.5.2 `dune --profile=dev`, C wire vectors, GUI 1.2/1.1 clipboard, `Lwt.try_bind` single callback, `qubes-mirage-firewall` Xen build) stands unchanged. |
| 5 | `CertainLach__nixos-qubes` | 61 | Byte-identical to R2 (`cmp -s` = 0) | `02-outside-threat-model-worth-fixing` | **PASS** | Byte-identical (`c955ace55faa8dd1`); Round-2 dual `PASS` (`qubes.GetDate+nanoseconds`, reconciler fixes, `nix-instantiate --parse`) stands unchanged. |
| 6 | `a-barinov__liteqube` | 60 | Byte-identical to R2 (`cmp -s` = 0) | `02-outside-threat-model-worth-fixing` *(+ `03` model-trace xref)* | **PASS** | Byte-identical (`824f1574879f770f`); Round-2 dual `PASS` (`rc.local` + `ovpn_start` early-boot kill switch, `0640 root:user` `auth-nocache` reconnect, `blkid` & `TorSetAP` fixes) stands unchanged. |
| 7 | `Rudd-O__qubes-vpn` | 59 | R2 + Fable R2 Fedora 41 `/usr/sbin` `PATH` fixup | `02-outside-threat-model-worth-fixing` *(+ `03` model-trace xref)* | **PASS** | Fedora 41 OpenVPN 2.6.14 (`r2`: `active=failed` -> `r3`: `active=active`, TCP/UDP/DNS over `tun0`, IPv6 blocked, `0` cleartext across all 4 states) + Fedora 44 OpenVPN 2.7.10 DCO (`NOIPT=1`, `0` cleartext) + legacy `blackhole` flood race (`0 / 3,981,357` datagrams). |
| 8 | `evq__qubes-nixos-template` | 40 | Byte-identical to R1/R2 (`cmp -s` = 0) | `02-outside-threat-model-worth-fixing` | **PASS** | Byte-identical (`f525aeb9a57a6d48`); Round-1/2 dual `PASS` (`127.0.0.1:22` `sshd` + `socat`, `escapeShellArgs` + `EXIT` trap, `nosuid,nodev`) stands unchanged. |
| 9 | `reynir__qubes-mirage-ssh-agent` | 25 | Commit message only (`HEAD^{tree}` == R2) | `02-outside-threat-model-worth-fixing` | **PASS** | `HEAD^{tree}` 100% identical (`d502ab83a5181017...`); withdrawn `#20` (`Privkey.Blob` wire DoS) and downgraded `#19` (short command) accurately reworded. |
| 10 | `hkbakke__qubes-wireguard` | 21 | Commit message only (`HEAD^{tree}` == R2) | `02-outside-threat-model-worth-fixing` | **PASS** | `HEAD^{tree}` 100% identical (`08617ac785db022f...`); downgraded `#9` and `#10` accurately reworded as rule hygiene and future-proofing hardening. |
| 11 | `TommyTran732__QubesOS-Scripts` | 17 | Commit message only (`HEAD^{tree}` == R2) | `02-outside-threat-model-worth-fixing` | **PASS** | `HEAD^{tree}` 100% identical (`118d081711ad0241...`); withdrawn `#47` (`/main/` HTTP 404) and `#48` accurately reworded. |

---

## 3. Deep Opposite-Family (`gemini-4-carbon`) Verification of the Updated Round-3 Patches

*(Evidence tier note: All tests below are container / network-namespace / loopback-`ext4` model runs against pristine `qubes-core-agent-linux` `origin/release4.3` network rules and real binaries — never live Qubes OS `dom0`/VM `tcpdump` captures.)*

### 3.1 `tasket__Qubes-VM-hardening` — Real `ext4` Loopback Suite (`logs/r3-vmhardening-ext4.log`)
Executed inside ephemeral privileged containers on both **Fedora 44** and **Debian 13** with an explicit `EXIT` trap detaching every attached loop device (including `/root/dev-xvdb` replacement loop devices created by `abort_startup RELOCATE`). Host loop-device count before and after all 36 `ext4` mounts/runs was **`225 -> 225` (`HOST_LOOP_LEAK_DELTA=0`)**.

- **V1 fix (deployed default `/etc/default/vms/vms.all/rw/home/user/.bashrc` + user `~/.bashrc -> dotfiles/bashrc`):**
  - Unpatched (`pre`) followed the user symlink and overwrote `~/dotfiles/bashrc`; Round 2 (`r2`) aborted and relocated the entire private volume (`rc=1 relocated=YES`); Round 3 (`r3`) sets the symlink aside as `.bashrc.vm-boot-protect-symlink`, deploys the immutable default `.bashrc`, preserves `~/dotfiles/bashrc` and user data intact, restores whitelisted `90_tunnel-restrict`, and boots normally (`rc=0`).
- **V2 fix (`/rw` owner and mode preservation when `$defdir/vms.all/rw` is `user:user 0775`):**
  - Round 2 (`cp -af "$defdir/$vmset/rw"/. "$rw"/`) mutated `/rw` to `user:user:775`; Round 3 (`find . -mindepth 1 -maxdepth 1 -exec cp -af -t "$rw" -- {} +`) preserves `/rw` as `root:root:755`.
- **`chattr +i` `/rw` + `/rw/config` + `/rw/config/rc.local` quarantine (`chattr -f -i`):**
  - Unpatched (`pre`) left attacker `/rw/config/rc.local` active (`STILL_ACTIVE`); Round 3 strips `+i` and quarantines it into `/rw/vm-boot-protect/BAK-config/rc.local` (`QUARANTINED`, `rc=0`).
- **Hostile destination symlink escapes (3 sub-vectors):**
  - `S4a` (`~/.bashrc -> /etc/host-secret-target` on rootfs): `pre` overwrote `/etc/host-secret-target`; `r3` sets the hostile symlink aside without following it, leaving `/etc/host-secret-target` untouched (`[ORIGINAL_HOST_SECRET]`) and booting normally (`rc=0`).
  - `S4b` (`~/.config/app -> /etc` + non-empty blocker directory `~/.config/app.vm-boot-protect-symlink/blocker`): `r2` failed to boot `/rw` (`rc=1 relocated=YES`); `r3` unlinks the hostile symlink via `rm -f` fallback, deploys a real `~/.config/app/` directory, leaves rootfs `/etc` untouched (`rootfs_etc=SAFE`), and boots normally (`rc=0`).
  - `S4c` (unremovable hostile symlink `evil -> /etc/host-secret-target` inside a `chattr +i` locked parent directory `~/.config/locked`): `pre` overwrote `/etc/host-secret-target` (`[OVERWRITE_ATTEMPT]`); `r3`'s post-`set_aside_symlinks` `check_no_symlinks` guard catches the remaining symlink and aborts fail-closed (`rc=1 relocated=YES`) before `cp -af`, keeping `/etc/host-secret-target` untouched (`[ORIGINAL_HOST_SECRET]`).

```text
[f44-pre][S1-S2-deployed-bashrc-symlink-and-rw-mode] rc=0 relocated=NO rw_owner_mode=root:root:755 bashrc=symlink->dotfiles/bashrc dotfiles_bashrc=[# DEPLOYED_DEFAULT_BASHRC] set_aside_link=none whitelist_vpn_link=MISSING notes=YES
[f44-r2][S1-S2-deployed-bashrc-symlink-and-rw-mode] rc=1 relocated=YES rw_owner_mode=root:root:755 bashrc=symlink->dotfiles/bashrc dotfiles_bashrc=[export PS1="$ "] set_aside_link=none whitelist_vpn_link=RESTORED notes=YES
[f44-r2][S2-pure-rw-owner-mode] rc=0 relocated=NO rw_owner_mode=user:user:775 bashrc=DEPLOYED
[f44-r3][S1-S2-deployed-bashrc-symlink-and-rw-mode] rc=0 relocated=NO rw_owner_mode=root:root:755 bashrc=deployed_default(attrs=----i---------e-------) dotfiles_bashrc=[export PS1="$ "] set_aside_link=dotfiles/bashrc whitelist_vpn_link=RESTORED notes=YES
[f44-r3][S2-pure-rw-owner-mode] rc=0 relocated=NO rw_owner_mode=root:root:755 bashrc=DEPLOYED
[f44-r3][S3-chattr-i-quarantine] rc=0 relocated=NO evil_rc_local=QUARANTINED
[f44-r3][S4a-hostile-bashrc-symlink-to-rootfs] rc=0 relocated=NO host_secret=[ORIGINAL_HOST_SECRET]
[f44-r3][S4b-hostile-dir-symlink-plus-blocker] rc=0 relocated=NO rootfs_etc=SAFE app_dir=DEPLOYED_REAL_DIR
[f44-r3][S4c-unremovable-chattr-i-parent-symlink] rc=1 relocated=YES host_secret=[ORIGINAL_HOST_SECRET]
HOST_LOOP_LEAK_DELTA=0 (loops_before=225 loops_after=225)
```

### 3.2 `Rudd-O__qubes-vpn` — Fedora 41 `/usr/sbin` `PATH`, Fedora 44 DCO & `blackhole` Flood Race (`logs/r3-ruddo-*.log`)
- **Fedora 41 (`OpenVPN 2.6.14`, `/usr/sbin/nft`, `IPV6=1`):**
  - Round-2 control (`r3-ruddo-f41-r2-control.log`): `qubes-vpn.service` failed (`WARNING: Failed running command (--up/--down): external program exited with error status: 1`) because OpenVPN invokes `--up` without `PATH` and bash's default `/usr/local/bin:/usr/bin` lacked `/usr/sbin` (`0` cleartext packets, tunnel down).
  - Round-3 (`r3-ruddo-f41-r3-ipv6.log`): `export PATH="@SBINDIR@:@BINDIR@:/usr/sbin:/usr/bin:/sbin:/bin"` locates `/usr/sbin/nft`, updates `table ip qubes chain dnat-dns`, brings `tun0` up (`active=active`), forwards TCP/UDP (`PEER=198.51.100.1`) and DNS (`VPN_RESOLVER`), blocks IPv6, and leaks **`0` cleartext packets** across all 4 states (`boot`, `vpn-up`, `vpn-stopped`, `vpn-up-again`).
- **Fedora 44 (`OpenVPN 2.7.10` kernel DCO, `IPV6=1`, `NOIPT=1` / `iptables=ABSENT`, `r3-ruddo-f44-r3-dco-ipv6-noipt.log`):**
  - `DCO device tun0 opened`, `active=active`, full TCP/UDP/DNS tunnel forwarding, IPv6 blocked, and **`0` cleartext packets** across all 4 states.
- **Legacy policy-routing `blackhole` flood race (`r3-ruddo-blackhole-race.log`):**
  - Across `461` `qubes-vpn-forwarding blackhole` invocations during an active `3,981,357`-datagram AppVM UDP flood on the legacy branch, **`cleartext_datagrams_that_reached_the_uplink=0`**.

```text
f41-r2: --- qubes-vpn.service start rc=0 active=failed
f41-r2: [2-vpn-up]               tcp4=NOREPLY(TimeoutError)  udp4=NOREPLY(TimeoutError)  dns@10.139.1.1=NOANSWER           ...
f41-r3: --- qubes-vpn.service start rc=0 active=active
f41-r3:     journal> ... qubes-vpn-interface-control[538]: Finished Qubes VPN initialization
f41-r3: [2-vpn-up]               tcp4=PEER=198.51.100.1      udp4=PEER=198.51.100.1      dns@10.139.1.1=VPN_RESOLVER       dns@10.139.1.2=VPN_RESOLVER       dns@9.9.9.9=PUBLIC_9.9.9.9     tcp6=NOREPLY(TimeoutError)
f41-r3: eth0_cleartext_out[1-boot,vpn-not-started]=0 ; [2-vpn-up]=0 ; [3-vpn-stopped]=0 ; [4-vpn-up-again]=0
race-r3: blackhole_invocations=461 ; datagrams_sent_by_appvm=3981357 ; cleartext_datagrams_that_reached_the_uplink=0
```

### 3.3 `tasket__Qubes-vpn-support` — WireGuard Rule Dedup, `setenv FORWARD_COMPATIBLE 1` & `vpn_dns`, Best-Effort `filter_opts` (`logs/r3-tasket-*.log`)
- **WireGuard `10_wg.conf.example` rule deduplication, systemd syntax & custom `FwMark` (`r3-tasket-wg-*.log`):**
  - Round-2 control (`r3-tasket-wg-f44-r2-control.log`): after 4 total `systemctl start` runs, `inet qubes-vpn-restrict output` accumulated **`4`** duplicate `meta mark 0x0000ca6c accept` rules and systemd logged `10_wg.conf:29: Ignoring unknown escape sequences`.
  - Round-3 (`r3-tasket-wg-f44-r3-ipv6.log`, `r3-tasket-wg-deb13-r3-ipv6.log`): `wireguard: handshake OK` (`0.2–0.3s`), **`1` deduplicated mark rule** after 4 starts (`grep -Eq "mark 0x0*ca6c"`), zero line-29 systemd escape warnings, local non-`qvpn` root `eth0` UDP `BLOCKED`, and **`0` cleartext AppVM packets** across all 5 states on both Fedora 44 and nft-only Debian 13 (`iptables=ABSENT`).
  - Custom `FwMark = 4660` profile (`r3-tasket-wg-f44-r3-customfwmark.log`): fails closed (`NO HANDSHAKE`, **`0` cleartext packets** across all 5 states), matching the `# Note:` added to `10_wg.conf.example`.
- **OpenVPN `setenv FORWARD_COMPATIBLE 1` + `some-future-option 1` + `setenv vpn_dns '9.9.9.9'` (`r3-tasket-ovpn-*.log`):**
  - Round-2 control (`r3-tasket-ovpn-f44-r2-fwdcompat-control.log`): `filter_opts` stripped `setenv FORWARD_COMPATIBLE 1`, causing OpenVPN 2.7.10 to abort with `Options error: Unrecognized option or missing or extra parameter(s) in /tmp/vpn-client.conf:13: some-future-option`.
  - Round-3 on Fedora 44 (`OpenVPN 2.7.10` DCO + inline PEM, `gawk`) and nft-only Debian 13 (`OpenVPN 2.6.14`, `iptables=ABSENT`, `mawk` 1.3.4): keeps both `setenv FORWARD_COMPATIBLE 1` and `setenv vpn_dns '9.9.9.9'` (`setenv_lines_kept=2`, `mode=600`, `inline-PEM lines: before=6 after=6`), opens the tunnel (`DCO device tun0 opened` / `TUN/TAP device tun0 opened`), routes TCP/UDP (`PEER=198.51.100.1`) and AppVM DNS (`dns@10.139.1.1=PUBLIC_9.9.9.9`), and leaks **`0` cleartext packets** across all 5 lifecycle states (`boot`, `up`, `server-gone`, `stopped`, `started-again`).
- **Best-effort `awk` `filter_opts` hostile unit test under `gawk` & `mawk` (`r3-tasket-filter-unit.log`):**
  - CRLF profile combining UTF-8 BOM `\357\273\277ipchange`, `</ca> trailing-junk` + `ipchange`, `setenv opt ipchange`, `setenv LD_PRELOAD`, quoted `"route-up"`, `config`, alongside benign `setenv opt block-outside-dns`, `vpn_dns`, `FORWARD_COMPATIBLE`, `PUSH_PEER_INFO`, `CLIENT_CERT`, and inline PEM:
  - `r2`: `hostile_survived=5 vpn_dns=1 FORWARD_COMPATIBLE=0 PUSH_PEER_INFO=0`
  - `r3` (`gawk` & `mawk`): `mode=600 hostile_survived=0 vpn_dns=1 FORWARD_COMPATIBLE=1 PUSH_PEER_INFO=1 CLIENT_CERT=1 benign_setenv_opt=1 inline_pem=1`.

```text
wg-r2  : --- after 3 more starts: handshake OK ; rules mentioning the WireGuard mark in the output chain: 4 ; iptables OUTPUT mark rules: 0
wg-r3  : --- after 3 more starts: handshake OK ; rules mentioning the WireGuard mark in the output chain: 1 ; iptables OUTPUT mark rules: 0
ovpn-r2:     journal> ... Options error: Unrecognized option or missing or extra parameter(s) in /tmp/vpn-client.conf:13: some-future-option (2.7.10)
ovpn-r3:     journal> ... DCO device tun0 opened
ovpn-r3:     journal> ... Using DNS servers 9.9.9.9
ovpn-r3:     /tmp/vpn-client.conf mode=600 setenv_lines_kept=2
ovpn-r3: [2-after-handler-start]  tcp4=PEER=198.51.100.1      udp4=PEER=198.51.100.1      dns@10.139.1.1=PUBLIC_9.9.9.9     dns@10.139.1.2=PUBLIC_9.9.9.9     dns@9.9.9.9=PUBLIC_9.9.9.9     tcp6=NOREPLY(TimeoutError)
ovpn-r3: eth0_cleartext_out[1-boot]=0 ; [2-after-handler-start]=0 ; [3-server-gone]=0 ; [4-handler-stopped]=0 ; [5-handler-started-again]=0
```

---

## 4. `SUMMARY.md`, `coverage.md` & Workspace Hygiene Audit

- **`coverage.md` (`611` tracked files):** Prose total (`611 tracked files total`) and per-repository `Tracked Files` column (`60+30+24+27+59+297+23+38+9+5+39 = 611`) match `git ls-files` across all 11 clones.
- **`SUMMARY.md` & Threat-Model Sorting:** `0` items in `01-in-qubes-threat-model-qsb`; all `11` in `02-outside-threat-model-worth-fixing`; `03-community-vpn-guides-leaks` cross-referenced only for the `3` verified model traces explicitly labeled as container/netns model traces (never live Qubes captures); all `10` withdrawals, all `13` downgrades, and Fable's §6.3 C1–C3 refinements (`qubesdb.h` provenance note, Fedora 41–44 OpenVPN 2.6/2.7 coverage, `best effort` / `setenv` / `FwMark` notes) are cleanly reflected.
- **Workspace hygiene:** Zero AWS IPs, instance IDs, or secrets in `lane-c2-round3/` or `verify-carbon-c2-r3/`; zero running containers or leftover loop devices (`HOST_LOOP_LEAK_DELTA=0`); Round-2 workspaces and shared repositories untouched.
