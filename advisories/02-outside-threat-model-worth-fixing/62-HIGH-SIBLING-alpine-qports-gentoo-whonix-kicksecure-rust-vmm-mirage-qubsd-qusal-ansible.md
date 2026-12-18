# Sibling and community projects around Qubes: Alpine and Gentoo templates, Whonix and Kicksecure, `rust-vmm`, MirageOS unikernels, quBSD, qusal and ansible-qubes (24 findings)

Three bugs in projects that people run next to Qubes OS let one domain act with the authority of another. In the community Alpine template, a qube that dom0 policy limits to one git repository can read any repository on the git server. The Alpine template builder installs packages over plain HTTP with signature checks turned off. In quBSD, root in a jail can run commands as root on the FreeBSD host. If you use one of these projects, run its check under [Am I affected?](#am-i-affected); the other 21 findings are smaller.

These are security bugs for the users of those projects, not of a default Qubes OS installation. In the Alpine item, the attacker is a compromised qube that dom0 policy allows to call `ruddo.Git` for one repository; it controls the repository path it sends on stdin, and so crosses the dom0 qrexec policy. This was shown end to end on bare-metal Qubes OS 4.3.2 with the published `alpine325` template. In the Alpine builder, the attacker is anyone on the network path of a template build, who can replace packages; that wasn't run as an attack. In quBSD, root inside a jail reaches root on the FreeBSD host, shown on FreeBSD 14.5 in KVM. These projects are separate from Qubes OS and aren't installed by default, so they belong here and get no Qubes bulletin. The last section lists the first-pass claims that didn't survive review.

The qusal WireGuard item is hardening only. A malicious configuration can widen the dom0 firewall rule for the VPN qube to all hosts and ports. But as the maintainer pointed out, a compromised `sys-wireguard` can already send everything to one endpoint it picks, so the wider rule gives it nothing it needs.

| Status | 18 December 2026 |
|---|---|
| Rating | HIGH on this tracker's scale for users of the affected project, as noted per item |
| Affected | The upstream `HEAD` named in each item, re-checked with `git ls-remote` on 11 December 2026 |
| Shown by | Source-bound tests for all items. Many were later run on Qubes OS 4.3.2, FreeBSD or Whonix ([details](#how-it-was-shown)). |
| Fix | Patches `27` to `54` in [`ecosystem-xenstored-20261211`][eco] |
| Upstream | Issues and pull requests for most items, several merged or closed ([details](#fix-and-upstream)) |
| Workaround | None beyond not using the affected feature |

## Am I affected?

Run the check for each project you use. For the Alpine and Gentoo templates and the Mirage unikernels, run this in dom0:

```sh
qvm-ls --raw-data -O NAME,TEMPLATE | grep -i alpine
qvm-ls --raw-data -O NAME,TEMPLATE | grep -i gentoo
qvm-ls --raw-data -O NAME,KERNEL | grep -i mirage
```

For qusal WireGuard, run this in `sys-wireguard`:

```sh
grep -i 'Endpoint' /etc/wireguard/wireguard.conf
```

Anything other than `host:port` with a single port is suspect. In dom0, `qvm-firewall sys-wireguard list` should show one `accept` for your server only.

For Whonix `onion-grater`, this shows in `sys-whonix` which extra profiles are on:

```sh
ls /usr/local/etc/onion-grater-merger.d/ /etc/onion-grater-merger.d/
```

For quBSD, check on the FreeBSD host whether your quBSD checkout contains commit `7e92efc6` or older.

Items 1, 2, 17 and 18 need the community Alpine template. Items 8 and 9 need the Gentoo template. Items 5, 11 and 13 to 16 need Whonix or Kicksecure. Items 10 and 19 to 22 need a MirageOS unikernel that you installed yourself.

## Findings, most important first

| Item | Project and verdict |
|---|---|
| [1](#1-alpine-qports-git-remote-qubes) | Alpine `qports` `git-remote-qubes`: HIGH, crosses the dom0 qrexec policy |
| [2](#2-qubes-builder-alpine) | `qubes-builder-alpine`: HIGH, supply chain at build time |
| [3](#3-qubsd) | quBSD: HIGH, jail root to FreeBSD host root |
| [4](#4-qubesosrust-vmm-vm-memory) | `QubesOS/rust-vmm` `vm-memory`: MEDIUM, memory safety |
| [5](#5-whonix-onion-grater) | Whonix `onion-grater`: MEDIUM, opt-in profiles only |
| [6](#6-qusal-qusalsshagent) | qusal `qusal.SshAgent`: MEDIUM, left for an upstream filter |
| [7](#7-ansible-qubes) | ansible-qubes: HIGH as rated by review, memory exhaustion of the control qube |
| [8](#8-qubesosqubes-builder-gentoo) | `qubes-builder-gentoo`: supply chain at build time |
| [9](#9-qubesosqubes-gentoo-qubeseclass) | `qubes-gentoo` `qubes.eclass`: rollback only |
| [10](#10-palainpqubes-mirage-dnshole) | `qubes-mirage-dnshole`: MEDIUM |
| [11](#11-whonix-whonix-firewall) | Whonix `whonix-firewall`: hardening |
| [12](#12-qusal-qvm-wireguard) | qusal `qvm-wireguard`: LOW, hardening |
| [13](#13-to-16-whonix-and-kicksecure-helpers) to [16](#13-to-16-whonix-and-kicksecure-helpers) | Whonix and Kicksecure helpers: downgraded or hardening |
| [17](#17-alpine-qports-qubes-vm-core) | Alpine `qports` `qubes-vm-core`: functional, patch withdrawn |
| [18](#18-alpine-qports-qubes-input-proxy) | Alpine `qports` `qubes-input-proxy`: functional |
| [19](#19-to-22-mirageos-unikernels) to [22](#19-to-22-mirageos-unikernels) | MirageOS unikernels: downgraded, hardening or functional |
| [23](#23-and-24-unshipped-and-end-of-life-qubes-code) and [24](#23-and-24-unshipped-and-end-of-life-qubes-code) | Unshipped and end-of-life Qubes code: downgraded |

Rows were renumbered on 12 December 2026, when the qusal WireGuard item and the Alpine `qubes-vm-core` item moved down.

### 1. Alpine `qports` `git-remote-qubes`

At `ayakael.net/forge/qports` `b4549947`, the Alpine packaging deletes the trusted `QREXEC_SERVICE_ARGUMENT` on the server and stops sending it on the client, so the repository path comes from the stdin of the client. A qube that dom0 policy allows to call `ruddo.Git` for one repository only can pick another repository. HIGH, because it crosses the dom0 qrexec policy.

After the fix, the server selects the allowed repository, the escaping matches `systemd-escape`, and the APK checksum verification passes. On 12 December 2026 it was shown end to end on bare-metal Qubes OS 4.3.2, with the published `alpine325` template and the rebuilt package. A call allowed only for `repoA` returned `refs/heads/secret-in-repoB` before the fix and `repoA` only after. A normal `git clone qubes://` of the allowed repository works only after the fix ([proof][alpine-proof]). Patch [`38`](../../patches/verified/ecosystem-xenstored-20261211/38-alpine-qports-git-remote-qubes-qrexec-arg-v2.diff) (v2).

### 2. `qubes-builder-alpine`

At `e96243bf`, `prepare-chroot-base` fetches over `http://` and runs `apk.static --allow-untrusted`, so a network attacker can replace packages in the built template. HIGH, a supply-chain bug at build time.

With the fix, real Alpine 3.21 and 3.25 bootstraps run over HTTPS with signed packages and no `--allow-untrusted`. On 12 December 2026 a template built with the patched builder booted on bare-metal Qubes OS 4.3.2, with `/rw`, `/home`, `/usr/local` and `/dev/shm` mounted `nosuid,nodev` ([proof][alpine-proof]). A network attack on the stock builder wasn't run. Patches [`42`](../../patches/verified/ecosystem-xenstored-20261211/42-alpine-qubes-builder-alpine-hardening-v2.diff) (v2) and [`41`](../../patches/verified/ecosystem-xenstored-20261211/41-alpine-qports-ci-https-mirror.diff).

### 3. quBSD

At `BawdyAnarchist/quBSD` `7e92efc6`, `/compat` names that the jail controls and the login shell of the jail reach `eval` as root on the host. `xrdb -merge` runs the `.Xresources` of the jail through `cpp` as root on the host. A keyboard handler arms the paste gate on any release of the `v` or `Insert` key. HIGH, jail root to FreeBSD host root.

Pull request `#14` still covers all of issue `#13` after the rewrite of `qb-cmd` upstream (`f433e66`). Its follow-up commit `86d7cc8` reads the `.Xresources` of the jail inside the jail, which closes a symlink race in the first version of the fix. The shell regression suite fails 6 of 6 before and passes after, with a test of names that span several lines, and a C ASan and UBSan test passes 4 of 4. It was also run on FreeBSD 14.5 in KVM ([proof](../../proofs/BawdyAnarchist__quBSD__14/README.md)). Patch [`52`](../../patches/verified/ecosystem-xenstored-20261211/52-quBSD-host-command-and-clipboard-v2.diff) (v2).

### 4. `QubesOS/rust-vmm` `vm-memory`

For lazy Xen grants (`os-handle` `f811a5d0`, upstream `rust-vmm` `e2a837dd`), safe `VolatileSlice` and array operations on lazily mapped grant regions do null-pointer arithmetic, use element counts as byte lengths, and skip the mapping guard for atomics. Native tests segfault, and Miri reports undefined behaviour. MEDIUM, memory safety. The only Qubes consumer reviewed, `QubesOS/qubes-vhost-frontend` (formerly `xen-vhost-frontend`, now aimed at x86-64 PVH for the coming virtio-gpu preview), isn't shipped in Qubes 4.3.2.

143 unit tests and 36 doctests pass, 7 of 7 Miri tests of lazy grants pass, and `clippy` adds no warnings. The fix was later tested on bare-metal Xen 4.19.6 ([proof](../../proofs/QubesOS__rust-vmm__1/README.md)). Patches [`27`](../../patches/verified/ecosystem-xenstored-20261211/27-qubes-rust-vmm-lazy-grant-safety-v2.diff) and [`28`](../../patches/verified/ecosystem-xenstored-20261211/28-rust-vmm-upstream-lazy-grant-safety-v2.diff) (v2).

### 5. Whonix `onion-grater`

At `347c8f0a`, with OnionShare, Bisq, Cwtch, Wahay or another wildcard profile enabled, Workstation B can `DEL_ONION` the onion service of Workstation A and list it. The merger crashes on scoped profiles. MEDIUM, opt-in profiles only.

Mocked Tor control sessions pass 22 of 22 checks. The fix was later run on real Whonix 18 KVM images ([proof](../../proofs/Whonix__onion-grater__16/README.md)). The cross-workstation `HS_DESC` leak of four opt-in profiles, which the first patch couldn't fix, was shown live on Qubes-Whonix 18 and is described in [advisory 49](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#5-whonix-hardening-non-default-modes-and-example-profiles). Patches [`34`](../../patches/verified/ecosystem-xenstored-20261211/34-whonix-onion-grater-isolation-and-merger-v2.diff) (v2) and [`35`](../../patches/verified/ecosystem-xenstored-20261211/35-whonix-anon-gw-anonymizer-config-onion-grater-default.diff).

### 6. qusal `qusal.SshAgent`

The stdio of qrexec goes straight to the agent socket of the vault, so a client can add, remove or lock keys. MEDIUM. As agreed on [#148](https://github.com/ben-grande/qusal/pull/148#discussion_r4897693633), the filter was dropped from that pull request, because the maintainer prefers a filtering proxy in the packaging of the distributions, where more users and tests cover it. A socket-level filter test exists, and the filter was in the removed `53` v2, so there is no patch for this item.

### 7. ansible-qubes

At `Rudd-O/ansible-qubes` `0134e170`, a managed qube can send negative or huge length fields and make the control qube read without bound. HIGH as rated by the review; the effect is memory exhaustion of the control qube. 3 of 3 new tests and 16 of 16 upstream probes pass, and 5 and 10 MiB transfers are byte-identical. Upstream merged [`#23`](https://github.com/Rudd-O/ansible-qubes/pull/23) on 12 December 2026. [Advisory 56](56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md) describes the same fix with the live test. Patch [`54`](../../patches/verified/ecosystem-xenstored-20261211/54-ansible-qubes-length-bounds.diff).

### 8. `QubesOS/qubes-builder-gentoo`

At `c668a714`, unsigned lines appended to a clearsigned `DIGESTS` file are trusted, so a mirror or network attacker can swap the stage3 tarball. A supply-chain bug at build time, reproduced with the real signed Gentoo file of that day; the fix still accepts the real stage3. Patch [`30`](../../patches/verified/ecosystem-xenstored-20261211/30-qubes-builder-gentoo-clearsigned-digests.diff).

### 9. `QubesOS/qubes-gentoo` `qubes.eclass`

At `release4.2` `b166e173`, any signed tag on the same commit satisfies the check, so a malicious git mirror can roll back to an older signed release. Rollback only, with no code injection, shown with real Qubes-signed tags. The pull request was later tested on bare-metal Qubes OS 4.3.2 with the official Gentoo minimal template ([proof](../../proofs/QubesOS__qubes-gentoo__41/README.md)). Patch [`29`](../../patches/verified/ecosystem-xenstored-20261211/29-qubes-gentoo-release4.2-tag-verify-and-netvm-packaging.diff).

### 10. `palainp/qubes-mirage-dnshole`

At `2ea93b74`, there is no source-address check between client qubes, so client A can create NAT entries in the name of client B and inject into the flows of B. MEDIUM, and the missing source check was confirmed live. First shown with a shim harness. Later, on bare-metal Qubes OS 4.3.2, `main` processed DNS queries sent with a spoofed client address, and the maintainer's own fix [`#14`](https://github.com/palainp/qubes-mirage-dnshole/pull/14) dropped them ([proof](../../proofs/palainp__qubes-mirage-dnshole__14/README.md)). Patch [`50`](../../patches/verified/ecosystem-xenstored-20261211/50-qubes-mirage-dnshole-anti-spoofing.diff).

### 11. Whonix `whonix-firewall`

At `919cbd69`, the workstation rule `ip protocol != tcp` matches IPv4 only, so IPv6 UDP and ICMPv6 pass. The gateway still rejects forwarding. Hardening. In network namespaces, `udp6` was allowed before and blocked after, and 95 upstream dry-run checks pass. The pull request was later tested on Qubes OS 4.3.2 with a Whonix-Workstation 18 qube ([proof](../../proofs/Whonix__whonix-firewall__22/README.md)). Patch [`36`](../../patches/verified/ecosystem-xenstored-20261211/36-whonix-firewall-workstation-ipv6-nontcp.diff).

### 12. qusal `qvm-wireguard`

At `ben-grande/qusal` `ec65bd82`, dom0 reads `Endpoint` from `sys-wireguard` and passes it to `qvm-firewall add accept`. `Endpoint = 0.0.0.0/0:1-65535` opens the uplink to all hosts and ports when the administrator runs the tool. LOW, hardening, with no security impact demonstrated.

`Endpoint` comes from inside `sys-wireguard`, so the attacker would have to control that qube. As the maintainer noted on [#148](https://github.com/ben-grande/qusal/pull/148#discussion_r4897693727), a compromised `sys-wireguard` can already name any single endpoint, and one host it controls is enough to send all client traffic outside the tunnel, so the wider rule adds no real capability. An honest configuration names one host and one port, so in practice only a malicious or broken `sys-wireguard` produces the wide rule. The fix still keeps the dom0 rule to one host and one port, and parses `Endpoint=host:port` without spaces and IPv6 endpoints, which used to fail.

`pytest` passes 11 of 11, plus an `nftables` load test in a network namespace. In the [bare-metal end-to-end run of #148](../../proofs/ben-grande__qusal__148/README.md), `main` accepts `0.0.0.0/0:1-65535` and the pull request refuses it, and the audio qube gets `property-pre-set` on leave. Patch [`53`](../../patches/verified/ecosystem-xenstored-20261211/53-qusal-wireguard-endpoint-dns-and-audiovm-events-v3.patch) (v3, the head of #148 then).

### 13 to 16. Whonix and Kicksecure helpers

| Item | Component, what breaks, the verdict and the evidence |
|---|---|
| 13 | `qubes-whonix` `replace-ips` (`f4176a7`). Root follows the symlinks, FIFOs and hard links of `user` when it rewrites HexChat configurations on every boot. Downgraded: only Whonix IP literals are written. 9 of 9 edge cases are safe after, 4 of 9 before, and the pull request was later tested on Qubes OS 4.3.2 ([proof](../../proofs/Whonix__qubes-whonix__11/README.md)). Patch [`43`](../../patches/verified/ecosystem-xenstored-20261211/43-whonix-qubes-whonix-replace-ips-no-symlink-follow.diff). |
| 14 | Kicksecure `privleap` (`f78dcfdd`). `StreamStdin` carries over to the next action in the same configuration file. Hardening: no shipped configuration uses it. Shown by a parse test, and later live on Qubes OS 4.3.2 ([proof](../../proofs/Kicksecure__privleap__12/README.md)). Patch [`37`](../../patches/verified/ecosystem-xenstored-20261211/37-kicksecure-privleap-reset-stream-stdin.diff). |
| 15 | Kicksecure `open-link-confirmation` (`064fb33`). A string starting with `-` reaches the browser as an option. Downgraded: `xdg-open`, Python `webbrowser` and `qubes.OpenURL` already refuse it. Shown end to end with the real Debian `chromium` and `firefox-esr`, and later on Qubes OS 4.3.2 ([proof](../../proofs/Kicksecure__open-link-confirmation__6/README.md)). Patch [`45`](../../patches/verified/ecosystem-xenstored-20261211/45-kicksecure-open-link-confirmation-option-injection-v2.diff) (v2). |
| 16 | Whonix `kloak` `find_wl_compositor` (`bf7ab35`). A process of the same user can put a newline into the root `EnvironmentFile`. Downgraded: it isn't reachable on Qubes, and the shipped AppArmor profile blocks the `LD_PRELOAD` that was shown. Shown by the real `scan()` on a fake `/proc` and an AppArmor enforce test, and later in a Debian 13 KVM guest ([proof](../../proofs/Whonix__kloak__60/README.md)). Patch [`44`](../../patches/verified/ecosystem-xenstored-20261211/44-whonix-kloak-find-wl-compositor-env-injection.diff). |

### 17. Alpine `qports` `qubes-vm-core`

At `b4549947`, the OpenRC firewall service is an obsolete iptables script, `qubes-setup-dnat-to-ns` calls `systemctl`, and the updates-proxy check is inverted. Functional: the README of the project says the net qube and firewall roles are unsupported. This was MEDIUM with a fix until 12 December 2026. The stock services don't work, and patch `39` doesn't make them work either, so it is withdrawn.

It was checked with `abuild` fetch, verify and prepare on Alpine 3.21, `nft -c` and a DNAT test, and on 12 December 2026 end to end on bare-metal Qubes OS 4.3.2. An Alpine qube with `provides_network=True` forwards nothing with or without the patch (`ip_forward=0`). With the patch, `abuild verify` fails on Alpine 3.25 because of the checksum order, `qubes-iptables` stops at the upstream `/sbin/nft` check (Alpine has `/usr/sbin/nft`), and `qubes-core-netvm` points at a missing `network-proxy-setup` ([proof][alpine-proof]). Patch [`39`](../../patches/verified/ecosystem-xenstored-20261211/39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v3.diff) (v3) is withdrawn and kept as a record.

### 18. Alpine `qports` `qubes-input-proxy`

The sender never passes the device argument, so dom0 policies scoped to one device (`qubes.InputMouse +3-1234-5678-1 ...`) never match, and a device that is both keyboard and mouse is offered only as `qubes.InputMouse`. Functional, with no unauthorized input shown. The earlier claim that BusyBox `sed` turns the RPC name into `qubes.Inputumouse` is wrong: the template ships GNU sed 4.10, and the stock request is `qubes.InputMouse`.

End to end on bare-metal Qubes OS 4.3.2 with virtual uinput devices, the qrexec log of dom0 showed `qubes.InputMouse` for both devices before. After the fix it showed `qubes.InputMouse+3-1234-5678-1`, and `qubes.InputKeyboard+3-1234-5678-1` then `qubes.InputMouse+...` for the combined device ([proof][alpine-proof]). Patch [`40`](../../patches/verified/ecosystem-xenstored-20261211/40-alpine-qports-qubes-input-proxy-v2.diff) (v2, with the commit message corrected on 12 December and the code unchanged).

### 19 to 22. MirageOS unikernels

| Item | What breaks, the verdict and the evidence |
|---|---|
| 19. `mirage/mirage-qubes` (`9196ab9`) | Frame length checks, `read_line` and clipboard decoding. Almost every path is fed by dom0. Downgraded. Shown with a shim harness (T1 to T11), and later as a real qube on bare-metal Qubes OS 4.3.2 ([proof](../../proofs/mirage__mirage-qubes__84/README.md)). Patch [`46`](../../patches/verified/ecosystem-xenstored-20261211/46-mirage-qubes-frame-bounds-and-clipboard-v2.diff) (v2). |
| 20. `mirage/qubes-mirage-firewall` (`1c582c8`) | NAT source ports come from the unseeded `Stdlib.Random`. Hardening: only `sys-net` or a host on the path in the LAN can use it. Shown by source reading, and later live on bare metal ([proof](../../proofs/mirage__qubes-mirage-firewall__241-randomconv/README.md)). Upstream merged the fix as [`#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241) on 13 December 2026. Patch [`47`](../../patches/verified/ecosystem-xenstored-20261211/47-qubes-mirage-firewall-nat-port-rng-v2-on-top-of-07.diff) or [`48`](../../patches/verified/ecosystem-xenstored-20261211/48-qubes-mirage-firewall-nat-port-rng-v2-standalone.diff) (v2). |
| 21. `palainp/qubes-miragevpn` (`10287804`) | The reassembled inbound packet is discarded, so UDP replies that arrive through the tunnel as IPv4 fragments never reach the client qube. Functional. The claim that stock code forwards standalone non-first fragments isn't supported and is withdrawn: in the live run no fragment of the test replies reached the client. In the [bare-metal end-to-end run](../../proofs/robur-coop__qubes-miragevpn__25/README.md), 0 of 6 fragmented replies were delivered on `main` and 6 of 6 with [#25](https://github.com/robur-coop/qubes-miragevpn/pull/25). Patch [`51`](../../patches/verified/ecosystem-xenstored-20261211/51-qubes-miragevpn-fragment-reassembly.diff). |
| 22. `reynir/qubes-mirage-ssh-agent` (`d25eb2a7`) | Rejects every call on Qubes 4.1 and later (the `qubes.SshAgent+` prefix), and doesn't build against current `mirage-qubes`. Functional only: the security claim is refuted. Shown with a shim harness (S1 to S4), and later as a real qube ([proof](../../proofs/reynir__qubes-mirage-ssh-agent__20/README.md)). Patch [`49`](../../patches/verified/ecosystem-xenstored-20261211/49-qubes-mirage-ssh-agent-functional-v2.diff) (v2). |

### 23 and 24. Unshipped and end-of-life Qubes code

| Item | What breaks, the verdict and the evidence |
|---|---|
| 23. `QubesOS/qubes-gui-agent-wayland` (`for-review` `f1d8c106`) | Misuse of `wl_array_add()` sends compositor heap bytes into the clipboard or aborts the compositor. Downgraded: the package isn't shipped. Shown with an ASan harness and the real `libwayland-server`, and later live on bare-metal Qubes OS 4.3.2 ([proof](../../proofs/QubesOS__qubes-gui-agent-wayland__1/README.md)). Patch [`31`](../../patches/verified/ecosystem-xenstored-20261211/31-qubes-gui-agent-wayland-clipboard-size.diff). |
| 24. `QubesOS/qubes-vmm-xen-stubdom-legacy` (`63ae2dad`) and its GUI agent | DHCP option parsing and runt frames in the Mini-OS stubdomain, and GUI surface bounds. Downgraded: a guest against its own stubdomain, R4.1 only, which is end of life. Shown with an ASan harness. Patches [`32`](../../patches/verified/ecosystem-xenstored-20261211/32-qubes-vmm-xen-stubdom-legacy-dhcp-and-runt-frames.diff) and [`33`](../../patches/verified/ecosystem-xenstored-20261211/33-qubes-gui-agent-xen-hvm-stubdom-legacy-surface-bounds.diff). |

## Problems found in the first patches

| Patch | Problem the review found |
|---|---|
| `38`, `39`, `40` Alpine | Changed source files without updating the `APKBUILD` checksums, so `abuild verify` failed. `39` also added a source file with no checksum. The end-to-end run of 12 December found that `39` v3 still fails `abuild verify` on Alpine 3.25, with the checksum line out of `source=` order, and doesn't make the firewall role work, so it is withdrawn. `40` claimed a BusyBox `sed` bug that doesn't happen; the file now carries the corrected commit message, with the same code. |
| `42` Alpine builder | Copied signing keys only from the host, which has none on a normal Fedora or Debian builder, so the build failed closed. v2 ships the public keys of Alpine. |
| `34` `onion-grater` | Filtered the own `SETCONF DisableNetwork=1` of Bisq, broke deleting your own onion after a reconnect, and made scoped profiles fail. Its `HS_DESC` filter broke clients and was removed; that leak is now covered by `Whonix/onion-grater#15` and `#16` ([advisory 49](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)). |
| `52` quBSD | Validated names line by line with `grep`, so a name with a newline and one valid line still ran commands on the host. v2 checks the whole string with `case`. |
| `53` qusal | Forced `ssh-agent -P ""`, which broke loading of local smartcards in the vault, and subscribed to the wrong audio property event. v2 then wrote the policy arguments with `:` (`+property-set:audiovm`), which qrexec policy rejects, so the installed policy file wouldn't parse. v3, the head of #148 then (`5d329b7`), uses `_` (`+property-set_audiovm`), the name that qubesd checks. |
| `45` `open-link-confirmation` | Added `--`, which the `chromium` wrapper of Debian and Firefox ignore. v2 refuses any argument starting with `-` before anything runs. |
| `46` `mirage-qubes` | Decoded a clipboard format that dom0 never sends, rejected valid 60 KB lines split across chunks, and capped qrexec control frames too tightly. |
| `27`, `28` `rust-vmm` | Zero-length operations panicked with `EINVAL`, overlapping copies inside one grant region corrupted data, whole regions were mapped for 16-byte accesses, and write-only mappings broke atomics. |
| `47`, `48` Mirage firewall | Duplicated the DNS-reply check from the existing patch `07` and conflicted with it. v2 keeps only the RNG change. |
| `49` ssh-agent | Moved key loading to a new service with no client or policy, which broke the only documented way to add keys. |

## How it was shown

All items were first shown source-bound: unit and integration tests against the real upstream code, Alpine and Debian containers, isolated Linux network namespaces, ASan and UBSan C builds, Rust native tests and Miri, and an OCaml harness with stub modules. The Mirage patches were checked with a harness that compiles the real `.ml` files against stub modules.

Many items were later run in their real environment, each linked in its section. The Alpine items 1, 2, 17 and 18 ran end to end on bare-metal Qubes OS 4.3.2, with packages and a template built the way the project builds them; that run confirmed 1 and 2, withdrew the patch for 17 and corrected the reason given for 18 ([proof][alpine-proof]). quBSD ran on FreeBSD 14.5 in KVM. The Mirage unikernels ran as real qubes on bare-metal Qubes OS 4.3.2, including [`shared-memory-ring#46`](../../proofs/mirage__shared-memory-ring__46/README.md) and [`dnshole#13`](../../proofs/palainp__qubes-mirage-dnshole__13/README.md). qusal, the `rust-vmm` grant fix, the Wayland agent and the Gentoo overlay ran on bare metal. The Whonix and Kicksecure pull requests for items 11 and 13 to 15 ran on Qubes OS 4.3.2 as a KVM guest, `onion-grater#16` on Whonix 18 KVM images and on bare-metal Qubes-Whonix 18, and `kloak#60` in a Debian 13 KVM guest.

Still not run: the CI mirror patch `41`, the Gentoo builder patch `30` outside a container, a real Tor daemon for the `onion-grater` merger fixes, a physical smartcard, a real memory exhaustion of a managed qube, and the legacy stubdomain patches outside sanitizer harnesses.

## Fix and upstream

Patches [`27`](../../patches/verified/ecosystem-xenstored-20261211/27-qubes-rust-vmm-lazy-grant-safety-v2.diff) to [`54`](../../patches/verified/ecosystem-xenstored-20261211/54-ansible-qubes-length-bounds.diff) are in [`patches/verified/ecosystem-xenstored-20261211/`][eco]. Where review found a bug in the first patch, only the revised `v2` is published. The patches here were made against current upstream `HEAD`, so check for overlap with the earlier patches of advisories 44, 52, 54 and 56 before sending either upstream.

| Item | Upstream, as of 18 December 2026 |
|---|---|
| 1, 2, 17, 18 Alpine | The Alpine `qports` and `qubes-builder-alpine` live on a Forgejo instance where this audit has no account. They went by mail to their author on 12 December 2026 ([record](../../proofs/ayakael__qports__mail-series/README.md)), in two mails whose message IDs are under this table. He answered privately the same day and won't take reports from this audit, so no fix is expected there. |
| 3 quBSD | BawdyAnarchist's [`quBSD#13`](https://github.com/BawdyAnarchist/quBSD/issues/13) and [`#14`](https://github.com/BawdyAnarchist/quBSD/pull/14), open |
| 4 `rust-vmm` | [`rust-vmm/rust-vmm#221`](https://github.com/rust-vmm/rust-vmm/issues/221), open, an issue only because of the real-name sign-off; [`QubesOS/rust-vmm#1`](https://github.com/QubesOS/rust-vmm/pull/1), a draft pull request |
| 5 `onion-grater` | [`Whonix/onion-grater#15`](https://github.com/Whonix/onion-grater/issues/15) and [`#16`](https://github.com/Whonix/onion-grater/pull/16), open. [`Whonix/anon-gw-anonymizer-config#11`](https://github.com/Whonix/anon-gw-anonymizer-config/pull/11) and issue [`#10`](https://github.com/Whonix/anon-gw-anonymizer-config/issues/10) were closed by this audit on 16 December: on Qubes-Whonix 18 the default profile change didn't tighten filtering, because `onion-grater` matches the workstation by host there. |
| 6, 12 qusal | [`ben-grande/qusal#147`](https://github.com/ben-grande/qusal/issues/147) and [`#148`](https://github.com/ben-grande/qusal/pull/148), open; #148 was revised on 16 December |
| 7 ansible-qubes | [`Rudd-O/ansible-qubes#22`](https://github.com/Rudd-O/ansible-qubes/issues/22), closed as completed, and [`#23`](https://github.com/Rudd-O/ansible-qubes/pull/23), merged on 12 December |
| 8 Gentoo builder | [#11386](https://github.com/QubesOS/qubes-issues/issues/11386) (`P: default`) and [`qubes-builder-gentoo#15`](https://github.com/QubesOS/qubes-builder-gentoo/pull/15), open. DemiMarie asked on 14 December whether Sequoia should be used, and wrote on 17 December that "`sequoia-sqv` in the images is a good idea". |
| 9 Gentoo overlay | [#11387](https://github.com/QubesOS/qubes-issues/issues/11387) (`P: minor`) and [`qubes-gentoo#41`](https://github.com/QubesOS/qubes-gentoo/pull/41), open |
| 10 dnshole | [`palainp/qubes-mirage-dnshole#12`](https://github.com/palainp/qubes-mirage-dnshole/issues/12), closed as completed on 15 December. palainp agreed with point 1 on #12 and asked about point 2, and this audit's [`#13`](https://github.com/palainp/qubes-mirage-dnshole/pull/13) was revised to `7781c7e8` after his review. It was closed on 13 December in favour of the maintainer's own fix [`#14`](https://github.com/palainp/qubes-mirage-dnshole/pull/14), which passed the bare-metal test. |
| 11 `whonix-firewall` | [`Whonix/whonix-firewall#21`](https://github.com/Whonix/whonix-firewall/issues/21) and [`#22`](https://github.com/Whonix/whonix-firewall/pull/22), open |
| 13 `replace-ips` | [`Whonix/qubes-whonix#10`](https://github.com/Whonix/qubes-whonix/issues/10) and [`#11`](https://github.com/Whonix/qubes-whonix/pull/11), open |
| 14 `privleap` | Kicksecure's [`privleap#11`](https://github.com/Kicksecure/privleap/issues/11) was closed as completed by this audit on 18 December. A Kicksecure developer fixed both parts on their branch: `64790b14` stops an action from inheriting the previous action's `StreamStdin`. `b147e2b7` rejects a second `StreamStdin` key in the same action. Neither commit is on `master` yet. [`#12`](https://github.com/Kicksecure/privleap/pull/12) closed unmerged on 14 December because that branch already had the same change |
| 15 `open-link-confirmation` | [`Kicksecure/open-link-confirmation#5`](https://github.com/Kicksecure/open-link-confirmation/issues/5) and [`#6`](https://github.com/Kicksecure/open-link-confirmation/pull/6), open |
| 16 `kloak` | [`Whonix/kloak#59`](https://github.com/Whonix/kloak/issues/59) and [`#60`](https://github.com/Whonix/kloak/pull/60), open |
| 19 `mirage-qubes` | [`mirage/mirage-qubes#83`](https://github.com/mirage/mirage-qubes/issues/83) and [`#84`](https://github.com/mirage/mirage-qubes/pull/84), open; #84 was split into four commits on 13 December, with the design questions moved to [`#85`](https://github.com/mirage/mirage-qubes/issues/85) |
| 20 Mirage firewall | [`mirage/qubes-mirage-firewall#240`](https://github.com/mirage/qubes-mirage-firewall/issues/240), closed as completed, and [`#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241), merged on 13 December. palainp reviewed it on 12 December and pointed to `Randomconv`, as in `robur-coop/mnet`, and it was revised to `48746c8`. |
| 21 miragevpn | [`robur-coop/qubes-miragevpn#24`](https://github.com/robur-coop/qubes-miragevpn/issues/24) and [`#25`](https://github.com/robur-coop/qubes-miragevpn/pull/25), open |
| 22 ssh-agent | [`reynir/qubes-mirage-ssh-agent#19`](https://github.com/reynir/qubes-mirage-ssh-agent/issues/19) and [`#20`](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20), open; a smaller revision was pushed on 13 December |
| 23 Wayland agent | [#11388](https://github.com/QubesOS/qubes-issues/issues/11388) (`P: minor`) and [`qubes-gui-agent-wayland#1`](https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1), open |

The message IDs of the two Alpine mails are `<179706235706.2821853.11098308739323581918@proton.me>` and, after the end-to-end runs, `<179707759743.3248091.18259957295434899743@proton.me>`.

## Relation to earlier reports

[`44-LOW`](44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md) proposed the same `meta l4proto` firewall rule and a `replace-ips` guard; upstream `whonix-firewall` at `919cbd69` still has the old rule. [`52-MEDIUM`](52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md) covered other `kloak` issues. [`54-MEDIUM`](54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md) already withdrew the `mirage-qubes` clipboard claim, which matches this review. [`56-MEDIUM`](56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md) covered other `qusal` and `ansible-qubes` issues at the same commits.

## Refuted and downgraded claims

| Claim from the first pass | Outcome |
|---|---|
| The `gentoo-minimal` net qube fails open as a firewall | Refuted. Without `vif-route-qubes`, downstream vifs never come up, so it fails closed. It is a packaging bug and is fixed in `29`. |
| `open-link-confirmation` lets `qvm-open-in-dvm --dispvm=attacker` pick the target qube | Refuted. The real `qvm-open-in-vm` rejects unknown options and makes no qrexec call. The earlier result came from a mock. |
| `qubes-mirage-ssh-agent` lets any client wipe or inject keys | Refuted as a security issue. The agent can't be used on Qubes 4.1 or later at all. |
| `qubes-miragevpn` fragment smuggling | Downgraded. A peer that matches the NAT tuple can send a normal packet anyway. |
| `qubes-mirage-dnshole` blocklist bypass through the NAT cache | Downgraded. Any client can query another resolver directly. |
| Whonix Workstation IPv6 leak to the Internet | Downgraded. The gateway rejects forwarding and unsolicited input. |
| `privleap` `StreamStdin` gives root commands to the wrong caller | Downgraded. No shipped configuration enables `StreamStdin`. |
| The default profile of `onion-grater` exposes onion services across qubes | Downgraded. Only opt-in profiles grant `ADD_ONION` and `DEL_ONION`. |
| `qubes-vhost-frontend` panics have no effect across guests | Refuted as stated; see below. |

The `qubes-vhost-frontend` claim was re-checked on 12 December 2026 at `xenbus` `890f069` with a harness: the unmodified crate under `cargo test`, with `/dev/xen/*` replaced by a preloaded stand-in. Three bugs are real, all availability only. Guest virtio-mmio register writes panic the I/O thread of that guest, so it loses its own device. One guest can stop device add and remove for every guest until the daemon restarts, through a wait paced by the guest under the global lock, a lock-order deadlock or lock poisoning, while connected devices keep working. The device event channel is unbound right after setup; the daemon side is confirmed, the effect on interrupts isn't shown.

Two details of the earlier report were wrong. A `QUEUE_NUM` of `0x00100400` doesn't panic, it only over-maps the grants of the guest itself, while `0x01000400` does. And the subtraction at `mmio.rs:382` wraps without a panic in release builds. Nobody on Qubes OS 4.3 is affected: this is unreleased code for the virtio-gpu preview, which needs unpublished dom0 and guest kernel patches. It isn't sent until the preview is public; then the issue across guests goes first, after a re-run on real Xen.

[eco]: ../../patches/verified/ecosystem-xenstored-20261211/README.md
[alpine-proof]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5, the privleap row of 18 December by Claude Fable 5.1, reviewed by GPT 6.3 Astra.
