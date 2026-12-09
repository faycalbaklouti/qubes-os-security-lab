# Lane C2, Round 2 (VPN, MirageOS, VM hardening, NixOS) — verification against my Round-1 review

Reviewer: `anthropic/claude-fable-5-2` (skeptical verifier). Workspace: `runs/expansion-20261209/verify-fable-c2-r2/`.
Subject: `lane-c2-round2/` (11 patches, `SUMMARY.md`, `coverage.md`, `tests/`, `logs/`).
Yardstick: every item of `verify-fable-c2/review.md` (Round 1, the text as of 10:35 UTC; a copy is in `r1-snapshot/`).
This is the Fable half only. I did not read or use the Carbon Round-2 review, so this file alone does not meet the "Fable + Gemini" bar.

## 1. Bottom line

Ten of the eleven patches pass. One, `tasket__Qubes-VM-hardening`, still needs a small change: everything I asked for in Round 1 is fixed, but one hunk merged from the second review brings back, for an optional feature, the failure I objected to in Round 1 (a qube that boots without its private storage). A tested fixup is in `fixups/`.

All six Round-1 regressions are gone, my Round-1 fixups and Carbon's merged hunks work together, and each Round-1 failure still shows up when I run the Round-1 patch through the same harness, so a pass here is not a blind test.

| # | Repository | Round 1 | Round 2 | What I checked this round | Still open |
|---|---|---|---|---|---|
| 1 | `mirage__mirage-qubes` | NEEDS-CHANGE | **PASS** | Callback runs once. Real pastes arrive intact at the right window. Seven encoders byte-identical to frames laid out by the C compiler from the Qubes header. Whole library builds for Xen under dune's dev profile with 0 warnings. `qubes-mirage-firewall` builds. | three nits (§4.1) |
| 2 | `tasket__Qubes-vpn-support` | NEEDS-CHANGE | **PASS, with notes** | WireGuard handshakes within 0.3–1.2 s and carries traffic. OpenVPN 2.7 kernel data channel works. `setenv vpn_dns` kept. 0 cleartext packets in every state of 35 runs. | T1–T5 (§4.2), none blocking |
| 3 | `Rudd-O__qubes-vpn` | NEEDS-CHANGE | **PASS, with one portability note** | 0 leaked datagrams in the race (Round-1 patch: 105,924). Works with OpenVPN 2.6.20, 2.6.23 and 2.7.10. IPv6 blocked. "DNS to the ISP" gone from the commit message. | P1: fails closed on Fedora 41 (§4.3) |
| 4 | `tasket__Qubes-VM-hardening` | NEEDS-CHANGE | **NEEDS-CHANGE (small)** | Symlinked dotfiles boot normally. Whitelisted link restored. Immutable-flag bypass closed. 0 loop devices left behind. | V1, V2 (§4.4), fixup supplied |
| 5 | `CertainLach__nixos-qubes` | NEEDS-CHANGE | **PASS** | `qubes.GetDate+nanoseconds` answers with nanoseconds; no argument answers with seconds. | one comment nit |
| 6 | `a-barinov__liteqube` | NEEDS-CHANGE (small) | **PASS** | 0 cleartext at boot through the real `rc.local` (Round-1 patch: 9). Reconnect after the client dropped to `user` works. Refuted claims gone from the commit message. | none |
| 7 | `hkbakke__qubes-wireguard` | accept | **PASS (unchanged)** | byte-identical to Round 1 | commit message (C1) |
| 8 | `reynir__qubes-mirage-ssh-agent` | accept | **PASS (unchanged)** | byte-identical to Round 1 | commit message (C1) |
| 9 | `Rudd-O__qubes-network-server` | accept | **PASS (unchanged)** | byte-identical to Round 1 | commit message (C1) |
| 10 | `evq__qubes-nixos-template` | accept | **PASS (unchanged)** | byte-identical to Round 1 | none |
| 11 | `TommyTran732__QubesOS-Scripts` | accept | **PASS (unchanged)** | byte-identical to Round 1 | commit message (C1) |

Verdict count: 10 PASS, 1 NEEDS-CHANGE (small), 0 to be thrown away. `SUMMARY.md` and `coverage.md` pass the five checks I was asked to make (§6), with three corrections.

**Before anything is published:**

1. **V1/V2, VM-hardening.** Apply `fixups/tasket__Qubes-VM-hardening.r2-fixup.diff` or an equivalent (§4.4).
2. **C1, four commit messages.** The patches for `hkbakke`, `ssh-agent`, `network-server` and `TommyTran732` were copied byte for byte, so their commit messages still state two claims that `SUMMARY.md` withdraws and six that it downgrades (§6.3). Reword them. That changes the patch bytes and `SHA256SUMS.txt`; the code hunks stay the same.
3. **`coverage.md`** says "610 tracked files total". Its own column adds up to 611, and so do my clones.

**Recommended, not blocking:** one `PATH` line for `Rudd-O__qubes-vpn` (§4.3, tested), four small points in `tasket__Qubes-vpn-support` (§4.2, tested fixup), a code comment in `nixos-qubes` (§4.5).

## 2. Mechanical checks (task item 1)

All pass. Logs: `logs/step1-mechanical.log`, `logs/step1-upstream-heads.log`.

- `sha256sum -c --strict patches/SHA256SUMS.txt`: 11/11 OK, 11 manifest lines for 11 patch files.
- `cmp -s` against `lane-c2-vpn-mirage-hardening/patches/`: the five unchanged patches are byte-identical; the six updated ones differ, as they should.
- `git am --whitespace=error` on fresh `git clone --no-hardlinks` copies of `/srv/qubes-lab/community-repos/<slug>`: 11/11 apply, one commit each, `git diff --check` clean, no hard-linked objects.
- Author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` on all 11, exactly one `Co-authored-by: sisyphus-dev-ai` trailer each, no `Signed-off-by`.
- Base commits equal `coverage.md` and the live upstream default-branch heads (`git ls-remote` at 10:20 UTC) for all 11.
- Shell syntax (`sh -n` / `bash -n`) of every file the six updated patches touch that starts with a shell shebang: 35 files, 0 errors. The six `printf '%s` formats with a line break inside the quotes that I reported in Round 1 are gone (`logs/r2-shell-syntax.log`).

```
sha256sum rc=0
manifest lines: 11 ; patch files: 11
cmp -s rc=0  hkbakke__qubes-wireguard.patch  r1=38cd94beee4647e1 r2=38cd94beee4647e1
cmp -s rc=0  reynir__qubes-mirage-ssh-agent.patch  r1=c5edeb36a7f90812 r2=c5edeb36a7f90812
cmp -s rc=0  Rudd-O__qubes-network-server.patch  r1=db3a0f8e4bbc0389 r2=db3a0f8e4bbc0389
cmp -s rc=0  evq__qubes-nixos-template.patch  r1=f525aeb9a57a6d48 r2=f525aeb9a57a6d48
cmp -s rc=0  TommyTran732__QubesOS-Scripts.patch  r1=9c5a37ab45021559 r2=9c5a37ab45021559
```

**What the six updated patches contain.** I built four trees per repository (upstream; Round-1 patch; Round-1 patch plus my fixup; Round-1 patch plus Carbon's fixup) and compared each with the Round-2 tree (`interdiff/`, `logs/step2-interdiff-stats.log`). `Rudd-O__qubes-vpn` Round 2 is exactly the Round-1 patch plus my fixup (0 differing lines). The other five contain my fixup, Carbon's hunks, and a few lines of the lane's own: the same "established flow" rule for the old iptables code path in `tasket`, a `FwMark` line injected into the WireGuard profile, and the two fixups' versions of `qubes.GetDate` merged into one.

**The lane's own tests.** I ran copies of all 11 test scripts (only the scratch path redirected into my workspace) on my own clones, before and after the patch. All 22 runs give the same test headers, PASS/FAIL lines, result values and `TOTAL_FAILS` as the lane's logs: `logs/lane-tests-comparison.txt`. One of them needed a second run, and the reason is worth knowing: see §8, "qvpn group".

## 3. How I tested, and what kind of evidence this is

Nothing here is a live Qubes run. I did not touch dom0 or the lab's Qubes VM; their package state is not part of this review and is unverified. The evidence tiers are the same as in Round 1:

- **Model trace (network).** A privileged container with `--network none` plays the VPN qube; three network namespaces play the AppVM, the upstream network and the VPN provider. The Qubes side is the pristine `origin/release4.3` export of `qubes-core-agent-linux` (commit `e1cf5585`, still the live branch head): the real rule files loaded by the real `qubes-iptables`, the real `qubesagent/firewall.py`, the real `network-proxy-setup.sh` and `qubes-setup-dnat-to-ns`, and the `vif-route-qubes` commands including the flowtable. Leak sensor: `tcpdump` on the qube's `eth0`, outgoing, counting every packet not addressed to the VPN endpoint.
- **Real programs.** OpenVPN 2.7.10 (Fedora 44), 2.6.23 (Fedora 43), 2.6.20 (Fedora 42), 2.6.14 (Fedora 41 and Debian 13, the latter without iptables), kernel WireGuard, systemd running the projects' own unit files, ext4 on loop devices with real `chattr`, real sudo, real `blkid`, gawk and mawk. The Fedora 41/42/43 images are new this round; their definitions are in `containers/`.
- **OCaml.** The real sources with real Lwt, Cstruct, Logs, Fmt, Ohex under dune's dev profile (OCaml 5.5.2, dune 3.24.2); only the Xen vchan transport is an in-memory stand-in. Wire frames come from a C program compiled with `-Wall -Wextra -Werror -fsanitize=address,undefined` against the upstream header, in both its `main` and `release4.3` versions (the generated frames are identical).

**Controls.** Every pass is paired with a run that fails for the right reason:

- With no VPN software the model forwards and the sensor counts: 10 packets per round with IPv6 off, 8 to 15 with IPv6 on (`logs/ctl-novpn-*.log`).
- The unpatched code still shows each Round-1 leak (`ctl-pre-*`).
- The Round-1 patch still shows each Round-1 regression (`ctl-r1-*`).
- Each reviewer's Round-1 fixup alone still shows the gap the other one found (`ctl-r1fable-*`, `ctl-r1carbon-*`).

Volume: 104 VPN model runs (56 on the Round-2 patch, 33 controls, 15 on the Round-2 patch plus my optional fixups), one line each in `logs/vpn-runs-summary.txt`; 19 ext4 runs; 5 OCaml variants; 4 builds. Scripts are in `tests/`. The `t20`–`t52` scripts are the Round-1 ones with the tree selection changed, plus additions marked "Round-2".

About the excerpts below: they are copied from the named log files. Long lines are cut and the cut is marked `...`; labels such as `r1 :` or `r2 :` in front of a line say which variant it comes from (`pre` = unpatched, `r1` = Round-1 patch, `r1fable` / `r1carbon` = Round-1 patch plus one reviewer's fixup, `r2` = the Round-2 patch under review, `r2fix` = Round 2 plus my optional fixup). `tests/check-review-excerpts.py` verifies every excerpt line against `logs/`.

## 4. The six updated patches (task item 2)

### 4.1 `mirage__mirage-qubes` — PASS

| Round-1 item | Round 2 | Evidence |
|---|---|---|
| The client callback could run twice (the interface promises once) | Fixed: once. If setting up the connection fails, the callback gets one `Error` and the channel is closed. | `logs/mirage-rt-r2.log` |
| Every real paste was dropped; a paste could be delivered mangled; a 2-byte paste killed the listener (unpatched) | Fixed. The agent now announces GUI protocol 1.2, so the daemon puts the target window in the header. Pastes of 1, 2, 12 and 65,000 bytes arrive intact; with two windows each paste reaches the right one. | same |
| Does it build, and does `qubes-mirage-firewall` still build? | Yes. The whole library (9 modules plus `lib/ipv4`) compiles for the Xen target under dune's dev profile, where warnings are errors: 0 compiler output lines. The firewall builds; its hash equals the one in the lane's log. | `logs/mirage-devprofile-r2.log`, `logs/mirage-fw-r2-build.log` |
| "Negative frame length crash" overstated; `decode_msg_*` and QubesDB-path guards unreachable | Downgraded in `SUMMARY.md` (downgrades 3–5). The commit message now speaks of "unbounded buffering on data channels". | §6 |
| "Critical OCaml Protocol Library" | Wording gone. | §6 |

**Carbon's merged hunks, checked against the C header.** I laid out `msg_create`, `msg_map_info`, `shm_cmd`, `msg_shmimage`, `msg_wmname`, `msg_window_hints` and `msg_configure` with the C compiler from `qubes-gui-protocol.h` and compared the bytes with what the OCaml encoders emit:

```
pre : wire:make_msg_create                           MISMATCH   mirage=36 bytes  C=36 bytes  first difference at byte 12
pre : wire:make_msg_mfndump (3 frame numbers)        MISMATCH   mirage=44 bytes  C=52 bytes  first difference at byte 12
pre : GUI.create_window x=11 y=22 333x444: daemon reads WRONG      type=130 len=24 x=333 y=444 width=11 height=22 parent=0 override_redirect=0
r2  : wire:make_msg_create                           MATCH      36 bytes, identical to the C frame
r2  : wire:make_msg_map_info                         MATCH      20 bytes, identical to the C frame
r2  : wire:make_msg_mfndump (3 frame numbers)        MATCH      52 bytes, identical to the C frame
r2  : GUI.create_window x=11 y=22 333x444: daemon reads CORRECT    type=130 len=24 x=11 y=22 width=333 height=444 parent=0 override_redirect=0
```

So Carbon was right: upstream sends width and height where the daemon expects the position, and Round 2 corrects it. All seven encoders now match byte for byte.

**Do the two reviewers' changes fit together?**

```
r1  : qrexec client callback fails after `Ok         2-TIMES    invocations=[Ok -> Error(Failure("application error after receiving the flow"))] async_exception_hook=not-called ...
r2  : qrexec client callback fails after `Ok         ONCE       invocations=[Ok] ...
r1  : daemon paste "hello world!" (1 window)         DROPPED    frame=clip2_hello_world_v1_1.bin hdr.window=12 len=12  window 1: nothing  listen=running
r2  : daemon paste "hello world!" (1 window)         DELIVERED  frame=clip2_hello_world_v1_2.bin hdr.window=1 len=12  window 1: paste intact  listen=running
r2  : daemon paste for window 2 (2 windows)          DELIVERED  frame=clip2_hello_world_v1_2_win2.bin hdr.window=2 len=12  window 1: nothing; window 2: paste intact  listen=running
```

One integration detail the lane got right: Carbon's Round-1 fixup on its own does not compile under the dev profile (`unused value port_of_int`, `logs/mirage-devprofile-r1carbon.log`). Round 2 uses that function in both places and compiles clean.

**Is announcing protocol 1.2 safe?** I listed every place where `qubes-gui-daemon` branches on the agent's version, in `main` and in `release4.3` (`logs/gui-daemon-version-branches.txt`). The only threshold between 1.1 and 1.2 is the clipboard header field. All others are at 1.4 or higher, so nothing else changes for the unikernel.

**Does a real caller still fit?** The one GUI user I know of, `cfcs/mirage-framebuffer` (`qubes/framebuffer_qubes.ml`, read from GitHub, not built), calls `create_window ~x:0l ~y:0l ~width ~height` in the natural order and passes 32-bit frame numbers to `make_msg_mfndump`. Both match the corrected encoders.

Nits, none blocking:

- `make_msg_mfndump` now needs a list of `int32`; before, it accepted a list of anything and ignored the values. The commit message says "preserving all public .mli signatures", which is true of the `.mli` files, but `formats.ml` has none, and there this type got narrower. Say so in the commit message.
- The new "invalid vchan port" branch cannot be reached with the real vchan library: a port is the decimal form of a number, and the library accepts any non-empty string of letters, digits, `_` and `-`. It is harmless, but "so invalid ports do not raise uncaught async exceptions" describes something that cannot happen.
- A paste whose window field matches no window goes to the most recently created window. A current daemon never sends such a frame to a 1.2 agent, and it stays inside the same qube.

### 4.2 `tasket__Qubes-vpn-support` — PASS, with notes

| Round-1 item | Round 2 | Evidence |
|---|---|---|
| A: with OpenVPN 2.7's kernel data channel the VPN is "up" but passes nothing | Fixed on Fedora 44: all five states, also with IPv6 on, with the forced-disabled loader, with the `vpn-handler-egress` service, and with an inline-certificate profile. | `logs/r2-tasket-ovpn-f44-*.log` |
| B: WireGuard mode never connects | Fixed on both images. Also with a split tunnel (no default route) and without keepalive. | `logs/r2-tasket-wg-*.log` |
| C: `setenv vpn_dns` silently removed | Fixed: the line is kept and the AppVM's DNS goes to the chosen resolver through the tunnel. | `logs/r2-tasket-ovpn-*-setenvdns.log` |
| "Options cannot bypass the filter" (refuted) | Withdrawn in `SUMMARY.md` as a security boundary. My Round-1 hostile profile: 0 of 3 hooks run now. See T4. | `logs/r2-tasket-ovpn-*-evil1.log` |
| Leak on templates without iptables is a window, not a permanent state | `SUMMARY.md` now says so. Reproduced: 9 cleartext packets at boot unpatched, 0 patched. | `logs/ctl-pre-tasket-ovpn-deb13.log` |

```
r1  : --- wireguard: NO HANDSHAKE (tunnel never comes up)
r2  : --- wireguard: handshake OK
r2  :     first handshake after: 0.3s from 'systemctl start' ; interface fwmark: 0xca6c ; FwMark line in /tmp/vpn-client.conf: 1 ; mode 600
r2  :     output: oifname "eth0" meta l4proto udp meta mark 0x0000ca6c accept
```

The WireGuard fix in Round 2 is Carbon's, and it is tighter than mine. My Round-1 fixup opened the qube's own output chain in WireGuard mode, as upstream's workaround does. Round 2 keeps the chain closed and lets through only UDP that carries WireGuard's own mark. I checked the difference with a root process in the VPN qube that forces a packet out of `eth0`:

```
r1fable: --- VPN qube's own root process, UDP forced out eth0 (SO_BINDTODEVICE), tunnel up: plain: SENT, reply=PEER=10.137.0.50 ; with SO_MARK 51820: SENT, reply=PEER=10.137.0.50
r2  : --- VPN qube's own root process, UDP forced out eth0 (SO_BINDTODEVICE), tunnel up: plain: BLOCKED (sendto: Operation not permitted) ; with SO_MARK 51820: SENT, reply=PEER=10.137.0.50
```

The marked packet in the second half is my own probe; setting a mark needs root, as joining the `qvpn` group does. The `eth0_cleartext_out[own]=1` lines in the WireGuard logs count that probe and nothing else; AppVM traffic is 0 in every state.

**The old iptables code path.** Round 2 adds four "established flow" rules and a mark rule there too; nobody had tested them. I ran that path on a Qubes 4.0/4.1-style ruleset (the legacy rule files Qubes still ships, loaded with `iptables-restore`). This is not a Qubes 4.3 configuration and not a real 4.1 system. Unpatched, the tool works there with the userspace data channel and is dead with the kernel one; Round 2 works with both, WireGuard included, with 0 cleartext packets (`logs/*-legacy41-*.log`).

**mawk.** Debian's default `awk` is mawk, not gawk. The new filter gives the same result under mawk 1.3.4 (`logs/r2-tasket-ovpn-deb13-mawk-*.log`).

Notes, none blocking. T1, T2 and T4 are fixed in the optional `fixups/tasket__Qubes-vpn-support.r2-fixup.diff`, which I tested (`logs/r2fix-tasket-*.log`).

- **T1, cosmetic.** The line that should add the WireGuard rule only once looks for `0xca6c`, but nft prints `0x0000ca6c`. One more identical rule is added at every start: 4 after four starts, 1 with the fixup. The iptables branch gets it right.
- **T2, cosmetic.** The new `sed` line makes systemd log a second "Ignoring unknown escape sequences" warning at every load (an upstream line already causes one).
- **T3, limitation.** A profile with its own `FwMark` (I used 4660) connects to nothing, because only mark 51820 is let through. It fails closed, 0 cleartext. Say so in the example file's comment.
- **T4, wording.** The new filter is better than the old one. It removes all ten hostile lines of my first two profiles (plain, double-quoted, single-quoted with tabs, `--` prefix, a backslash inside the name, a nested `config`, and the file-writing options `log`, `status`, `writepid`), and OpenVPN itself refuses a hook written as an inline block. Three forms still run a hook as root on OpenVPN 2.6.14 and 2.7.10:

  ```
      EXECUTED/WRITTEN  setenv-opt-ipchange  as root
      EXECUTED/WRITTEN  after-close-tag-ipchange  as root
      EXECUTED/WRITTEN  bom-ipchange  as root
  ```

  They are `setenv opt <directive>`, which the filter passes on purpose although OpenVPN treats the rest of the line as an ordinary directive; a directive placed after an inline block whose closing tag has trailing text; and a first line that starts with a byte-order mark. `SUMMARY.md` already says the filter is not a security boundary, and the profile is a root-owned file the user chose, so this changes no claim. But the commit message ("while stripping script/plugin/file/config overrides") reads as complete. Write "best effort". With the optional fixup all three are stripped.
- **T5, compatibility.** Every `setenv NAME` line except `vpn_dns`, `opt` and `CLIENT_CERT` is now removed. A profile that relies on `setenv FORWARD_COMPATIBLE 1` to tolerate an option this OpenVPN does not know no longer starts ("Unrecognized option", fails closed); with my Round-1 fixup, which did not filter `setenv`, it connects. Rare, but it should be in the commit message.

One remark on the lane's own test: its WireGuard case also passes on the unpatched tree (`logs/lane-test-tasket__Qubes-vpn-support-pre.log`), so it shows that WireGuard works after the patch, not that the patch fixed it. My `r1` control above shows that.

### 4.3 `Rudd-O__qubes-vpn` — PASS, with one portability note

The Round-2 tree is the Round-1 patch plus my fixup, nothing else. All four items hold:

| Round-1 item | Round 2 | Evidence |
|---|---|---|
| New cleartext window in `blackhole` on the legacy code path | Closed: 0 datagrams in two runs. The Round-1 patch leaks again in the same harness. | below |
| Forwards nothing with OpenVPN 2.6/2.7 (`link_mtu` no longer exported) | Works with 2.6.20 (Fedora 42), 2.6.23 (Fedora 43) and 2.7.10 (Fedora 44; kernel data channel on and off, no iptables binaries, point-to-point topology). | `logs/r2-ruddo-f4*.log` |
| IPv6 leaves in cleartext when IPv6 is enabled | Blocked. Unpatched: 5–6 cleartext packets in every state. | `logs/ctl-pre-ruddo-*-ipv6.log` |
| "DNS goes to the ISP" (refuted) | Not in the commit message any more, withdrawn in `SUMMARY.md`. | §6 |

```
pre : cleartext_datagrams_that_reached_the_uplink=0
r1  : datagrams_sent_by_appvm=2748712
r1  : cleartext_datagrams_that_reached_the_uplink=105924
r2  : datagrams_sent_by_appvm=2685758
r2  : cleartext_datagrams_that_reached_the_uplink=0
```

As in Round 1, the leaking case is the script's pre-nftables branch, exercised standalone. The lab host was busy, so `blackhole` ran fewer times during the flood than in Round 1 (107 and 285 times in my two runs).

**P1, portability: on Fedora 41 the patched package fails closed.** This is my own Round-1 fixup, which I had only run on Fedora 44. Inside the `--up` script `PATH` is bash's built-in default, which on Fedora is `/usr/local/bin:/usr/bin` (`logs/bash-default-path.txt`); the service's own `PATH` does not reach it. On Fedora 41 and older, `nft` lives in `/usr/sbin`, so the script does not find it, takes its iptables branch and stops:

```
UPENV: PATH=/usr/local/bin:/usr/bin (bash then uses its built-in default)
UPENV: nft found by command -v: NO
UPENV: tun_mtu=1500
iptables: No chain/target/match by that name.
WARNING: Failed running command (--up/--down): external program exited with error status: 1
```

Nothing leaks: 0 cleartext in every state of three runs, but the VPN never comes up (`logs/r2-ruddo-f41-*.log`, `logs/r2-ruddo-upenv-f41.log`). Fedora 42 and later merged `/usr/sbin` into `/usr/bin`, which is why 42, 43 and 44 work. Fedora 41 is end-of-life, so I do not hold the patch back for it. (I did not check which Fedora templates the lab's Qubes 4.3.2 has.) One line fixes it: `fixups/Rudd-O__qubes-vpn.r2-fixup.diff` sets `PATH` at the top of the script. With it, Fedora 41 works (three runs, IPv6 blocked, 0 cleartext) and Fedora 43/44 are unchanged (`logs/r2fix-ruddo-*.log`). The commit message's "tunnels forward properly under OpenVPN 2.6 and 2.7" is true for Fedora 42 and later only, unless that line goes in.

### 4.4 `tasket__Qubes-VM-hardening` — NEEDS-CHANGE (small)

Real `vm-boot-protect.sh` on real ext4 volumes (loop devices presented as `/dev/xvdb`), real `chattr`, on Fedora 44 and Debian 13.

| Round-1 item | Round 2 | Evidence |
|---|---|---|
| A qube with `~/.bashrc -> dotfiles/bashrc` and `~/bin -> .local/bin` booted without its private storage | Fixed: normal boot; the links are kept as `*.vm-boot-protect-symlink`, real immutable files take their place. | `logs/r2-vmhardening-ext4-*.log` |
| An unprivileged process could force that state with one symlink (`~/.config`) | Fixed for the protected startup paths. | `logs/r2-vmhardening-claims-*.log` |
| The whitelisted link `90_tunnel-restrict` (made by tasket's own VPN tool) was not restored | Fixed: restored, as a single entry and through a whitelisted directory. | same |
| `/rw/vm-boot-protect` symlink wrote onto the root filesystem | Still fixed. | same |
| Sudo claim (refuted), whitelist claim (to withdraw) | Withdrawn in `SUMMARY.md`. On Debian 13 the tool still ends with "a password is required". | §6 |
| `~/.config` can be renamed by the user (design gap) | Unchanged, and `SUMMARY.md` now says so. | same |
| Five broken `printf` formats | Repaired. | §2 |

All five boot scenarios of Round 1 end in `exit=0 ; normal boot` on both images. With the Round-1 patch the same harness shows both Round-1 failures again (`logs/ctl-r1-vmhardening-ext4-f44.log`).

**Carbon's immutable-flag finding is real, and Round 2 closes it.** Someone who was root in the qube in an earlier session sets the immutable flag on `/rw/config`. The unpatched tool then cannot move the directory aside, reports success, and the planted `rc.local` stays in `/rw/config`, where Qubes runs it as root at boot. (I checked that the file is still in place, not its execution; the log line words it as "runs".)

```
pre :     [config-dir] exit=0 ; normal boot ; attacker rc.local: STILL ACTIVE at /rw/config/rc.local (runs as root at this boot) ; /rw/config attrs=[ie] /rw attrs=[e] ; user data: important notes
r2  :     [config-dir] exit=0 ; normal boot ; attacker rc.local: quarantined in /rw/vm-boot-protect/BAK-config ; /rw/config attrs=[e] /rw attrs=[e] ; user data: important notes
```

The same holds with the flag on the file as well, and with the flag on the root of the volume. A second boot on the same volume also works. With the append-only flag (`chattr +a`) instead, Round 2 cannot move the directory either. It then sets the volume aside and the qube starts without `/rw`, so the planted file does not run. That is fail-closed and acceptable; clearing `+a` together with `+i` would turn it into a normal boot.

**Loop devices.** Each test run keeps a ledger of the devices it attached and detaches exactly those, by number. All 19 runs end balanced, for example `attached by this run=15 detached=15 still attached with this run's backing files: none`. A copy of the lane's own test, run in a throw-away container, also left none (§8).

**V1, regression from the merged default-deployment hunk.** The tool can deploy default files from the template; the README's example is `/etc/default/vms/vms.all/rw/home/user/.bashrc`. Carbon found that the unpatched copy step writes through a symlink sitting at such a path. That is real:

```
pre :     [~/.bashrc -> /etc/opt/existing-root-file (an existing file on the root filesystem)] exit=0 ; normal boot ; that rootfs file now: OVERWRITTEN with the default (written THROUGH the link) ...
```

Round 2 stops the write, but by setting the whole private volume aside:

```
r2  :     [~/.bashrc -> dotfiles/bashrc] exit=1 ; private volume RELOCATED (qube starts without its /rw) ; ~/.bashrc: symlink -> dotfiles/bashrc ...
r2  :       script> Symlink detected in default destination path: /mnt/rwtmp/home/user/.bashrc
r2fix:     [~/.bashrc -> dotfiles/bashrc] exit=0 ; normal boot ; ~/.bashrc: deployed default (root, attrs=[ie]) ; ~/dotfiles/bashrc: export PS1="$ " ; set-aside link: dotfiles/bashrc ; /rw owner=root:root 755 ; user data: important notes
```

So an administrator who deploys a default `.bashrc`, with a user who keeps `.bashrc` as a link into a dotfiles directory, gets a qube that comes up without its private storage at every boot. Unpatched, that qube boots (and the user's dotfile is overwritten through the link). For a deployed path below a directory that is not immutable (I used `~/.config/app/`, and planted the link while preparing the volume), an unprivileged process can cause the same on purpose with one symlink, since `~/.config` is writable by the user. This is the failure I objected to in Round 1, back for this one feature.

Scope: only qubes that use `vm-boot-protect-root` together with deployment files below a user-writable directory. A default install has no such files. The shipped `ibrowse` tag is not affected, because it rebuilds `/home` first; it still works (section D of `logs/r2-vmhardening-r2checks-*.log`: bookmarks kept, cookies gone, defaults deployed).

**V2, side effect of the same hunk.** The copy changed from `rw/*` to `rw/.`, so the owner and mode of the defaults directory are now applied to the root of the private volume. With a defaults tree owned by `user` (mode 775), `/rw` itself becomes `user:user 775`:

```
r2  :     [defaults dir owned by user:user 775] exit=0 ; normal boot ; ~/.bashrc: deployed default (user, attrs=[ie]) ; ~/dotfiles/bashrc: n/a ; set-aside link: none ; /rw owner=user:user 775 ; user data: important notes
```

Unpatched it stays `root:root 755`. With the installer's root-owned copies nothing visible changes, so this only bites a hand-made defaults tree.

**Fixup (tested):** `fixups/tasket__Qubes-VM-hardening.r2-fixup.diff`, 9 lines added and 5 removed. A symlink on a deployment path is set aside, exactly as the patch already does for the protected startup files, and the default takes its place; the entries are copied instead of the directory itself; `chattr -d -f -i` becomes `chattr -f -i` (`-d` is not "directory only", it clears the no-dump flag). With it, all three symlink cases boot normally, the root-filesystem file is untouched, `/rw` stays `root:root 755`, Carbon's immutable-flag cases still pass, and so do the five Round-1 scenarios and the four claims (`logs/r2fix-vmhardening-*.log`).

### 4.5 `CertainLach__nixos-qubes` — PASS

The script body, taken verbatim out of `default.nix`, called the way Qubes calls it (`logs/r2-nixos-getdate.log`):

| Variant | no argument | `+nanoseconds` (what `qvm-sync-clock` sends) | two arguments |
|---|---|---|---|
| unpatched | rc=1 | rc=0, seconds | accepted |
| Round-1 patch | rc=0, seconds | **rc=1 "invalid argument"** | rc=1 |
| Round 2 | rc=0, seconds | rc=0, nanoseconds | rc=1 |

Clock synchronisation works again. `nix-instantiate --parse` (Nix 2.36.0): `default.nix` and `package.nix` parse; `oobe.nix` fails before and after the patch with `undefined variable 'package'` and nothing imports it, which is what `SUMMARY.md` now says. The HTTPS-only download change that I asked to be mentioned is in the commit message.

Nit: the new comment says "Match upstream qubes.GetDate: any non-empty argument other than "0"". Upstream has no exception for "0" (it treats any non-empty argument as nanoseconds). Nobody sends "0", so nothing breaks; the comment should not say "match".

### 4.6 `a-barinov__liteqube` — PASS

| Round-1 item | Round 2 | Evidence |
|---|---|---|
| The kill switch did not exist until the VPN had connected once (9 cleartext packets at boot) | Fixed. Booted through the project's real `rc.local`: the drop rule is there at the instant forwarding is switched on; 0 cleartext while connecting, while up and after the client exits; IPv6 blocked. | `logs/r2-liteqube-vpn-rclocal-*.log` |
| "A qube runs shell/Lua code in dom0" (refuted) | Gone from the commit message, withdrawn in `SUMMARY.md`. Through the real `sanitize_name()` 0 of 7 handlers run the payload; legitimate names with dots and dashes still work. | `logs/r2-liteqube-handlers-blkid.log` |
| "Zip-Slip" (refuted) | Gone from the commit message, withdrawn. | §6 |
| Hostile partition name runs as root (`eval $(blkid ...)`) | Still fixed, with real `blkid` on a real GPT partition. | same log |
| `TorSetAP+..` wipes the Tor qube's saved state | Still fixed; saved state survives, dotted names accepted. | `logs/r2-liteqube-torsetap.log` |
| Upstream does not support Qubes 4.2+ | `SUMMARY.md` now says so. | §6 |
| Broken `printf` | Repaired. | §2 |

```
r1  : [rc.local] rc=0 ip_forward after: 1 ; qubes-network=active ; uplink DROP rule at the instant forwarding was switched on: ABSENT
r1  : eth0_cleartext_out[1-boot,connecting,no-provider]=9
r2  : [rc.local] rc=0 ip_forward after: 1 ; qubes-network=active ; uplink DROP rule at the instant forwarding was switched on: present
r2  : eth0_cleartext_out[1-boot,connecting,no-provider]=0
```

**Carbon's reconnect finding is real, and the two fixes work together.** With `auth-nocache` in the profile (common in provider profiles), OpenVPN reads the credentials file again at every reconnect, by then running as `user`. With my Round-1 fixup alone the file is `600 root`: the client dies on the first reconnect. Nothing leaks, because the kill switch holds, but the VPN is gone. Round 2 makes the file readable for the group `user` and for nobody else:

```
r1fable:     credentials: /run/liteqube 700 root:root ; /run/liteqube/ovpn 700 root:root ; auth.txt 600 root:root ; readable by user: no ; by another account (nobody): no ; client runs as: user
r1fable:     journal> Dec 09 11:18:01 63358f8e23d7 openvpn[639]: Error opening 'Auth' auth file: /run/liteqube/ovpn/auth.txt: Permission denied (errno=13)
r2  :     credentials: /run/liteqube 711 root:root ; /run/liteqube/ovpn 750 root:user ; auth.txt 640 root:user ; readable by user: yes ; by another account (nobody): no ; client runs as: user
```

After the forced reconnect Round 2 is up again through the VPN with 0 cleartext, on OpenVPN 2.7.10 (kernel data channel on and off) and 2.6.23. Carbon's fixup alone, in turn, still leaks at boot (10 packets, `logs/ctl-r1carbon-liteqube-vpn-rclocal-f44-reconnect.log`). Only the merge has both. The drop rules are not duplicated by restarts (2 per address family throughout).

Two caveats, both unchanged from Round 1. The trace runs on my Qubes 4.3 model with iptables-nft, a platform liteqube does not support. And a qube that is not configured to start the VPN at boot forwards in the clear until the unit is started by hand (10 packets in that state, 0 from the moment the unit starts, `logs/r2-liteqube-vpn-manual-f44.log`).

## 5. The five unchanged patches

`hkbakke__qubes-wireguard`, `reynir__qubes-mirage-ssh-agent`, `Rudd-O__qubes-network-server`, `evq__qubes-nixos-template`, `TommyTran732__QubesOS-Scripts`: byte-identical to Round 1 (§2), so my Round-1 results stand and I did not repeat those tests. The lane's own tests reproduce on my clones (§2). Two optional fixups from Round 1 were not taken, which is fine for both: `conntrack -F` for `hkbakke` is only needed if the "old flows" claim were kept, and it is downgraded; and the `qubes.WaitForSession` exit status in the ssh agent stays 1, for which I found no breakage.

What is not fine is their commit messages: see C1 in §6.3.

## 6. `SUMMARY.md` and `coverage.md` (task item 3)

### 6.1 The five checks

| Check | Result |
|---|---|
| 0 QSBs | Yes, in both files: `advisories/01-in-qubes-threat-model-qsb/`: 0 items. |
| All 11 in `02` | Yes. All 11 rows of the `coverage.md` table start with `02-outside-threat-model-worth-fixing`. |
| `03` cross-reference only for the three leaks I saw, labelled as model traces | Yes. The three are `Rudd-O__qubes-vpn` (IPv6, only when enabled), `tasket__Qubes-vpn-support` (window at boot on templates without iptables) and `a-barinov__liteqube` (no kill switch). Both files call them "network-namespace / container model" traces and "NOT live Qubes" traces. `hkbakke` and the "DNS to the ISP" claim are excluded by name. Each precondition I asked for is stated. |
| All 10 refuted sub-claims withdrawn | Yes, one by one (table below). |
| All 13 downgrades applied | Yes, one by one (table below). |

I saw the three `03` items again this round, in the model: unpatched `Rudd-O` with IPv6 enabled, 6/5/5/5 cleartext packets over the four states, on Fedora 41, 43 and 44; unpatched `tasket` on Debian 13, 9 packets at boot and 0 afterwards; unpatched `liteqube`, 9 at boot and 9 after the client exits (14 with IPv6). Patched: 0 everywhere. They remain model traces and must not be called live Qubes traces.

| Round-1 ledger # | Refuted claim | Withdrawal in `SUMMARY.md` |
|---|---|---|
| 26 | liteqube: a qube runs shell/Lua code in dom0 | 1 |
| 32 | liteqube: Zip-Slip | 2 |
| 3 | tasket: options cannot get past `filter_opts` | 3 |
| 7 | Rudd-O: DNS sent to the ISP | 4 |
| 15 | mirage: inverted clipboard length arithmetic | 5 |
| 20 | ssh-agent: unsupported key type poisons the agent | 6 |
| 23 | VM-hardening: whitelist restores symlinks | 7 |
| 25 | VM-hardening: `%qubes NOPASSWD` stays active | 8 |
| 47 | QubesOS-Scripts: `/main/` URLs return 404 | 9 |
| 48 | QubesOS-Scripts: `dom0.sh` corrupts `anti-evil-maid.conf` | 10 |

Downgrades: Round-1 ledger numbers 9, 10, 12, 17, 18, 19, 27, 28, 35, 36, 37, 38, 41 are downgrades 1 to 13 in `SUMMARY.md`, in that order, each with the reason I gave.

### 6.2 Wording I asked to change in Round 1

All six are gone: "Two Live Cleartext Packet Leaks", "Critical OCaml Protocol Library", "Qubes 4.3 DNS Hijack" and "tested live" do not occur any more; "DomU-to-Dom0 shell & AwesomeWM Lua code execution" occurs once, inside its own withdrawal; "live leak" occurs only where that claim is downgraded. And the rule files the lane now tests against are the real thing: its `work/qubes43-net/network` is identical to `origin/release4.3`.

The commit messages of the six updated patches are clean as well: none mentions the ISP DNS claim, Zip-Slip, dom0 code execution, the inverted clipboard arithmetic or an active `NOPASSWD` rule.

### 6.3 Corrections still needed

**C1. Four commit messages contradict `SUMMARY.md`.** The five unchanged patches were kept byte for byte, commit message included. So what a maintainer would read still says:

| Patch | Sentence in the commit message | Status |
|---|---|---|
| `hkbakke__qubes-wireguard` | "Two fail-open leak conditions occur in bin/firewall on Qubes OS 4.3"; "when IPv6 is disabled (where table ip6 qubes does not exist)" | downgraded (#9, #10): 0 cleartext packets on a stock qube, and that table always exists |
| `reynir__qubes-mirage-ssh-agent` | "instead of storing them and causing every subsequent request_identities, sign_request, or remove_identity call to crash with Failure" | **withdrawn** (#20): the real parser cannot produce that request |
| same | "to prevent Invalid_argument crashes on short qrexec commands" | downgraded (#19): a handled error |
| `Rudd-O__qubes-network-server` | "so downstream routing entries are cleaned up when a NetVM shuts down"; "preventing nft argument injection"; "so newly created vif* interfaces do not inherit proxy_arp/proxy_ndp=1" | downgraded (#35, #36, #37): no effect on a real system |
| `TommyTran732__QubesOS-Scripts` | "fix 404 /main/ -> /master/ URL" | **withdrawn** (#47): the URLs answer HTTP 200 |

The code is fine. The text is not what the workspace's claim bar allows to be published or sent upstream. Rewording changes the patch files and their checksums; that the code is unchanged can then be shown by comparing the trees.

**C2. `coverage.md` total.** "610 tracked files total" should be 611: the table's own column adds up to 611, and so does `git ls-files` over my 11 clones.

**C3. Smaller accuracy points.**

- `SUMMARY.md` says the wire tests are "compiled against upstream Qubes C protocol headers". The lane's test takes `qubesdb.h` from the lab checkout on branch `fix/security-hardening`, which differs from upstream (it lacks the explicit 3-byte padding field). Size and offsets are the same, and my own frames, built from the upstream header, agree, so no result changes. Name the file that was used.
- The lane's `logs/fable-*.log` are the lane's re-runs of my Round-1 scripts on the Round-2 trees. They agree with mine, but "Fable real-program container logs" reads as if I had produced them. My runs are in this workspace.
- "OpenVPN 2.6/2.7 compatibility" for `Rudd-O__qubes-vpn` is shown in the lane's logs for 2.7.10 only. It holds for 2.6 on Fedora 42 and 43, not on Fedora 41 (§4.3).
- The commit message of `tasket__Qubes-vpn-support` should call the option filter best effort and mention the `setenv` and `FwMark` limits (T3–T5).

## 7. Fixups offered this round

In `fixups/`, with checksums in `fixups/SHA256SUMS.txt`. Each applies with `git apply --whitespace=error` on a fresh clone with the Round-2 patch applied, and gives exactly the tree I tested (`logs/r2-fixups-apply.log`). They are plain diffs, not commits.

| Fixup | Needed | What it changes | How it was tested |
|---|---|---|---|
| `tasket__Qubes-VM-hardening.r2-fixup.diff` | **yes** (V1, V2) | a symlink on a deployment path is set aside instead of setting the volume aside; entries are copied, not the directory; `chattr -f -i` | real ext4, Fedora 44 and Debian 13: 5 runs |
| `Rudd-O__qubes-vpn.r2-fixup.diff` | recommended (P1) | one `PATH` line in the up/down script | real OpenVPN 2.6.14 on Fedora 41 (3 runs), 2.6.23, 2.7.10, race test |
| `tasket__Qubes-vpn-support.r2-fixup.diff` | optional (T1, T2, T4, part of T5) | rule added once; no systemd warning; `setenv opt X` judged by `X`; inline block ends where OpenVPN ends it; byte-order mark stripped; `FORWARD_COMPATIBLE` and `PUSH_PEER_INFO` kept | real OpenVPN 2.6.14 and 2.7.10, gawk and mawk, WireGuard on both images: 10 runs |

## 8. Housekeeping, and what this review does not cover

**Limits.**

- **No live Qubes run.** Everything is a container or namespace model, a real-library test or a real build. dom0 and the lab's Qubes VM were not touched.
- **Host kernel.** The model runs on the lab host's kernel (7.0), which has the `ovpn` module. Whether OpenVPN 2.7 uses the kernel data channel depends on that. OpenVPN 2.6 found no kernel support here and used the userspace path.
- **One reviewer.** This is the Fable review.
- **The old iptables path** was run on an emulation of a Qubes 4.0/4.1 ruleset, not on such a system.
- **Not run, as in Round 1:** tasket's NetworkManager mode and the case where its service flag is missing; the liteqube SSH-tunnel modes, the udev-triggered path, RDP and Wi-Fi monitor; the nixos-qubes reconciler and installers beyond the lane's test; any NixOS build; mirage-qubes against a real GUI daemon or on Xen. New hunks checked only through the lane's test: `IFS= read -r` in liteqube's `lq-addkey`, and `set -f` in `SignalStorage` beyond a normal call.
- **The five unchanged patches** were not re-tested beyond the lane's scripts; my Round-1 results for them stand because the bytes are the same.

**Things on the shared lab host that a reader should know.**

- **"qvpn group".** At 10:39:47 UTC a `groupadd` that is not part of this review added `qvpn:x:988:` to the lab host's `/etc/group` (host journal). The lane's `tasket` test hard-codes gid 9989 for that group but reads the group table from the host, so on the host as it is now its test 1 fails (`DCO_REPLY=FAILED:handshake`, `TOTAL_FAILS=1`). Run inside a private mount namespace with the host's group file minus that line, which is the file as it was when the lane produced its log, the same copy gives `TOTAL_FAILS=0` and the lane's exact result lines. The patch is not at fault; the test depends on host state and should not.
- **Leftovers of the lane's tests on the host.** Several lane tests run as root with only a mount or network namespace around them and create directories and files outside the lane's workspace: `/etc/bashrc` (empty), `/etc/bashrc-insert`, `/etc/default/vms`, `/mnt/rwtmp`, `/usr/lib/qubes/init`, `/var/run/qubes-service`, `/var/run/qubes`, `/rw/config/vpn`, `/rw/config/tor`, `/home/user`, `/etc/protect`, `/var/lib/tor`, `/etc/polkit-1/localauthority/50-local.d`, `/tmp/bin`. Their dates are 06:42–06:58 and 10:10–10:24 today, before my runs. My runs of the copies changed none of them (`logs/host-paths-before-lane-tests.txt` and `-after-` are identical); I ran the VM-hardening copy in a container for that reason. I did not remove anything.
- **One loop device that is not mine.** `/dev/loop228`, backing file `/root/dev-xvdb`, appeared between 10:17 and 11:07, before my first test that uses loop devices. It is still attached; I left it alone. My own tests now detach devices by the number they attached (Round 1 matched on the path, which could have hit another session's device).
- **A slip of mine.** At 10:41 I ran plain `git status` in the 11 source repositories under `community-repos/`. `git status` takes and releases a lock file there, and the modification time of the 11 `.git` directories now reads 10:41. No content changed: same `HEAD`, index files still dated 07:02:13, work trees untouched, status clean. Later calls use `--no-optional-locks`.
- **Unchanged by me:** `lane-c2-round2/` (61 files hashed at the start and at the end, identical), `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, dom0. The Round-1 workspace was only read.
- **Left on the host by me:** three container images, `localhost/vfc2r2-f41`, `-f42` and `-f43`, needed to repeat the OpenVPN 2.6 runs. No containers, no loop devices. This workspace is about 370 MB.
