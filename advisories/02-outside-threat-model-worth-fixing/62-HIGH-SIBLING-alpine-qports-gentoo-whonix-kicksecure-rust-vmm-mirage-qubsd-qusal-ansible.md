# Sibling and community projects around Qubes: Alpine and Gentoo templates, Whonix and Kicksecure, `rust-vmm`, MirageOS unikernels, quBSD, qusal, and ansible-qubes

Four bugs in projects that people run next to Qubes let one domain act with another domain's authority. In the community Alpine template, a qube that dom0 policy limits to one git repository can read any repository on the git server. The Alpine template builder installs packages over plain HTTP with signature checks turned off. In quBSD, root in a jail can run commands as root on the FreeBSD host. In qusal, a malicious WireGuard config makes dom0 add a firewall rule that opens the VPN qube's uplink to everything.

None of these projects is Qubes OS itself, and none is installed by default, so nothing here is a Qubes security bulletin. Many first-pass claims did not survive review and are listed at the end.

| | |
|---|---|
| **Classification** | Folder `02`. HIGH for users of the affected community or sibling project, as noted per row. |
| **Affected versions** | The upstream `HEAD` named in each row, re-checked with `git ls-remote` on 11 December 2026. |
| **How it was proven** | Source-bound tests: unit and integration tests against the real upstream code, Alpine and Debian containers, isolated Linux network namespaces, ASan/UBSan C builds, Rust native tests and Miri, and an OCaml harness with stub modules. Nothing in this report was run in a live Qubes qube, a live `sys-whonix`, a FreeBSD jail, or a real Mirage build. |
| **Verified fix** | Patches [`27`](../../patches/verified/ecosystem-xenstored-20261211/27-qubes-rust-vmm-lazy-grant-safety-v2.diff) to [`54`](../../patches/verified/ecosystem-xenstored-20261211/54-ansible-qubes-length-bounds.diff) in [`patches/verified/ecosystem-xenstored-20261211/`](../../patches/verified/ecosystem-xenstored-20261211/README.md). Where review found a bug in the first patch, only the revised `v2` is published. |

## Findings, most important first

| # | Project (upstream `HEAD`) | What breaks | Verdict | Evidence | Patch |
|---|---|---|---|---|---|
| 1 | Alpine `qports` `git-remote-qubes` (`ayakael.net/forge/qports` `b4549947`) | The Alpine packaging deletes the trusted `QREXEC_SERVICE_ARGUMENT` on the server and stops sending it on the client, so the repository path comes from the client's stdin. A qube allowed only `ruddo.Git+<repo>` can pick another repository. | HIGH, crosses dom0 qrexec policy | Server selects the allowed repo after the fix; escaping matches `systemd-escape`; APK checksum verification passes | [`38`](../../patches/verified/ecosystem-xenstored-20261211/38-alpine-qports-git-remote-qubes-qrexec-arg-v2.diff) (v2) |
| 2 | `qubes-builder-alpine` (`e96243bf`) | `prepare-chroot-base` fetches over `http://` and runs `apk.static --allow-untrusted`, so a network attacker can replace packages in the built template | HIGH, build-time supply chain | Real Alpine 3.21 and 3.25 bootstraps over HTTPS with signed packages and no `--allow-untrusted` | [`42`](../../patches/verified/ecosystem-xenstored-20261211/42-alpine-qubes-builder-alpine-hardening-v2.diff) (v2), [`41`](../../patches/verified/ecosystem-xenstored-20261211/41-alpine-qports-ci-https-mirror.diff) |
| 3 | quBSD (`BawdyAnarchist/quBSD` `7e92efc6`) | Jail-controlled `/compat` names and the jail's login shell reach host-root `eval`. `xrdb -merge` runs the jail's `.Xresources` through `cpp` as host root. A keyboard handler arms the paste gate on any `v` or `Insert` key release. | HIGH, jail root to FreeBSD host root | Shell regression suite 6 of 6 fail before, pass after; multiline-name test; C ASan/UBSan test 4 of 4 | [`52`](../../patches/verified/ecosystem-xenstored-20261211/52-quBSD-host-command-and-clipboard-v2.diff) (v2) |
| 4 | qusal `qvm-wireguard` (`ben-grande/qusal` `ec65bd82`) | dom0 reads `Endpoint` from `sys-wireguard` and passes it to `qvm-firewall add accept`. `Endpoint = 0.0.0.0/0:1-65535` opens the uplink to everything when the admin runs the tool. | HIGH, VPN kill switch bypass | Unit tests; nftables load test in a network namespace | [`53`](../../patches/verified/ecosystem-xenstored-20261211/53-qusal-ssh-agent-wireguard-and-policy-v2.diff) (v2) |
| 5 | `QubesOS/rust-vmm` `vm-memory` lazy Xen grants (`os-handle` `f811a5d0`, upstream `rust-vmm` `e2a837dd`) | Safe `VolatileSlice` and array operations on lazily mapped grant regions do null-pointer arithmetic, use element counts as byte lengths, and skip the mapping guard for atomics. Native tests segfault; Miri reports UB. | MEDIUM, memory safety. The only Qubes consumer reviewed, `xen-vhost-frontend`, is an AArch64 proof of concept not shipped in Qubes 4.3.2. | 143 unit tests and 36 doctests pass; 7 of 7 Miri lazy-grant tests; `clippy` adds no warnings | [`27`](../../patches/verified/ecosystem-xenstored-20261211/27-qubes-rust-vmm-lazy-grant-safety-v2.diff), [`28`](../../patches/verified/ecosystem-xenstored-20261211/28-rust-vmm-upstream-lazy-grant-safety-v2.diff) (v2) |
| 6 | Whonix `onion-grater` (`347c8f0a`) with opt-in profiles | With OnionShare, Bisq, Cwtch, Wahay or another wildcard profile enabled, Workstation B can `DEL_ONION` Workstation A's onion service and list it. The merger crashes on scoped profiles. | MEDIUM, opt-in only | Mocked Tor control sessions: 22 of 22 checks | [`34`](../../patches/verified/ecosystem-xenstored-20261211/34-whonix-onion-grater-isolation-and-merger-v2.diff) (v2), [`35`](../../patches/verified/ecosystem-xenstored-20261211/35-whonix-anon-gw-anonymizer-config-onion-grater-default.diff) |
| 7 | Alpine `qports` `qubes-vm-core` (`b4549947`) | OpenRC firewall service is an obsolete iptables script, `qubes-setup-dnat-to-ns` calls `systemctl`, the updates-proxy check is inverted | MEDIUM; the README says NetVM and FirewallVM roles are unsupported | `abuild` fetch, verify and prepare; `nft -c`; DNAT test | [`39`](../../patches/verified/ecosystem-xenstored-20261211/39-alpine-qports-qubes-vm-core-openrc-firewall-proxy-v2.diff) (v2) |
| 8 | qusal `qusal.SshAgent` | qrexec stdio goes straight to the vault's agent socket, so a client can add, remove or lock keys | MEDIUM | Socket-level filter test | [`53`](../../patches/verified/ecosystem-xenstored-20261211/53-qusal-ssh-agent-wireguard-and-policy-v2.diff) (v2) |
| 9 | ansible-qubes (`Rudd-O/ansible-qubes` `0134e170`) | A managed qube can send negative or huge length fields and make the control qube read without bound | HIGH as rated by review; the effect is memory exhaustion of the control qube | 3 of 3 new tests; upstream probes 16 of 16; 5 and 10 MiB transfers byte-identical | [`54`](../../patches/verified/ecosystem-xenstored-20261211/54-ansible-qubes-length-bounds.diff) |
| 10 | `QubesOS/qubes-builder-gentoo` (`c668a714`) | Unsigned lines appended to a clearsigned `DIGESTS` file are trusted, so a mirror or network attacker can swap the stage3 tarball | Build-time supply chain | Reproduced with today's real signed Gentoo file; the fix still accepts the real stage3 | [`30`](../../patches/verified/ecosystem-xenstored-20261211/30-qubes-builder-gentoo-clearsigned-digests.diff) |
| 11 | `QubesOS/qubes-gentoo` `qubes.eclass` (`release4.2` `b166e173`) | Any signed tag on the same commit satisfies the check, so a malicious git mirror can roll back to an older signed release | Rollback only, no code injection | Real Qubes-signed tags | [`29`](../../patches/verified/ecosystem-xenstored-20261211/29-qubes-gentoo-release4.2-tag-verify-and-netvm-packaging.diff) |
| 12 | `palainp/qubes-mirage-dnshole` (`2ea93b74`) | No source-address check between client qubes, so client A can create NAT entries in client B's name and inject into B's flows | MEDIUM, source reading only | Shim harness; no live test | [`50`](../../patches/verified/ecosystem-xenstored-20261211/50-qubes-mirage-dnshole-anti-spoofing.diff) |
| 13 | Whonix `whonix-firewall` (`919cbd69`) | Workstation rule `ip protocol != tcp` matches IPv4 only, so IPv6 UDP and ICMPv6 pass. The gateway still rejects forwarding. | Hardening | Network namespaces: `udp6` allowed before, blocked after; 95 upstream dry-run checks | [`36`](../../patches/verified/ecosystem-xenstored-20261211/36-whonix-firewall-workstation-ipv6-nontcp.diff) |
| 14 | Whonix `qubes-whonix` `replace-ips` (`f4176a7`) | Root follows `user`'s symlinks, FIFOs and hard links when rewriting HexChat configs on every boot | Downgraded; only Whonix IP literals are written | 9 of 9 edge cases safe after, 4 of 9 before | [`43`](../../patches/verified/ecosystem-xenstored-20261211/43-whonix-qubes-whonix-replace-ips-no-symlink-follow.diff) |
| 15 | Kicksecure `privleap` (`f78dcfdd`) | `StreamStdin` carries over to the next action in the same config file | Hardening; no shipped config uses it | Parse test | [`37`](../../patches/verified/ecosystem-xenstored-20261211/37-kicksecure-privleap-reset-stream-stdin.diff) |
| 16 | Kicksecure `open-link-confirmation` (`064fb33`) | A string starting with `-` reaches the browser as an option | Downgraded; `xdg-open`, Python `webbrowser` and `qubes.OpenURL` already refuse it | End-to-end run with real Debian `chromium` and `firefox-esr` | [`45`](../../patches/verified/ecosystem-xenstored-20261211/45-kicksecure-open-link-confirmation-option-injection-v2.diff) (v2) |
| 17 | Whonix `kloak` `find_wl_compositor` (`bf7ab35`) | A same-user process can put a newline into the root `EnvironmentFile` | Downgraded; not reachable on Qubes, and the shipped AppArmor profile blocks the shown `LD_PRELOAD` | Real `scan()` on a fake `/proc`; AppArmor enforce test | [`44`](../../patches/verified/ecosystem-xenstored-20261211/44-whonix-kloak-find-wl-compositor-env-injection.diff) |
| 18 | Alpine `qports` `qubes-input-proxy` | BusyBox `sed` turns the RPC name into `qubes.Inputumouse` and device arguments are dropped | Functional, no unauthorized input shown | Live Alpine shell test | [`40`](../../patches/verified/ecosystem-xenstored-20261211/40-alpine-qports-qubes-input-proxy-v2.diff) (v2) |
| 19 | `mirage/mirage-qubes` (`9196ab9`) | Frame length checks, `read_line`, and clipboard decoding. Almost every path is fed by dom0. | Downgraded | Shim harness T1 to T11 | [`46`](../../patches/verified/ecosystem-xenstored-20261211/46-mirage-qubes-frame-bounds-and-clipboard-v2.diff) (v2) |
| 20 | `mirage/qubes-mirage-firewall` (`1c582c8`) | NAT source ports come from unseeded `Stdlib.Random` | Hardening; only `sys-net` or an on-path LAN host can use it | Source reading | [`47`](../../patches/verified/ecosystem-xenstored-20261211/47-qubes-mirage-firewall-nat-port-rng-v2-on-top-of-07.diff) or [`48`](../../patches/verified/ecosystem-xenstored-20261211/48-qubes-mirage-firewall-nat-port-rng-v2-standalone.diff) (v2) |
| 21 | `palainp/qubes-miragevpn` (`10287804`) | The reassembled inbound packet is discarded and the raw fragment is NATed | Functional | Shim harness | [`51`](../../patches/verified/ecosystem-xenstored-20261211/51-qubes-miragevpn-fragment-reassembly.diff) |
| 22 | `reynir/qubes-mirage-ssh-agent` (`d25eb2a7`) | Rejects every call on Qubes 4.1 and later (`qubes.SshAgent+` prefix) and doesn't build against current `mirage-qubes` | Functional only (security claim refuted) | Shim harness S1 to S4 | [`49`](../../patches/verified/ecosystem-xenstored-20261211/49-qubes-mirage-ssh-agent-functional-v2.diff) (v2) |
| 23 | `QubesOS/qubes-gui-agent-wayland` (`for-review` `f1d8c106`) | `wl_array_add()` misuse sends compositor heap bytes into the clipboard or aborts the compositor | Downgraded; the package is not shipped | ASan harness with real `libwayland-server` | [`31`](../../patches/verified/ecosystem-xenstored-20261211/31-qubes-gui-agent-wayland-clipboard-size.diff) |
| 24 | `QubesOS/qubes-vmm-xen-stubdom-legacy` (`63ae2dad`) and its GUI agent | DHCP option parsing and runt frames in the Mini-OS stubdomain; GUI surface bounds | Downgraded; guest to its own stubdomain, R4.1 only (end of life) | ASan harness | [`32`](../../patches/verified/ecosystem-xenstored-20261211/32-qubes-vmm-xen-stubdom-legacy-dhcp-and-runt-frames.diff), [`33`](../../patches/verified/ecosystem-xenstored-20261211/33-qubes-gui-agent-xen-hvm-stubdom-legacy-surface-bounds.diff) |

Items 1, 2, 7 and 18 need the community Alpine template. Items 10 and 11 need the Gentoo template. Items 6, 13 to 17 need Whonix or Kicksecure. Items 12 and 19 to 22 need a MirageOS unikernel you installed yourself.

## Problems found in the first patches

| Patch | Problem the review found |
|---|---|
| `38`, `39`, `40` Alpine | Changed source files without updating the `APKBUILD` checksums, so `abuild verify` failed. `39` also added a source file with no checksum. |
| `42` Alpine builder | Copied signing keys only from the host, which has none on a normal Fedora or Debian builder, so the build failed closed. v2 ships Alpine's public keys. |
| `34` `onion-grater` | Filtered Bisq's own `SETCONF DisableNetwork=1`, broke deleting your own onion after a reconnect, and made scoped profiles fail. Its `HS_DESC` filter broke clients and was removed; cross-qube `HS_DESC` observation is still open. |
| `52` quBSD | Validated names line by line with `grep`, so a name with a newline and one valid line still ran commands on the host. v2 checks the whole string with `case`. |
| `53` qusal | Forced `ssh-agent -P ""`, which broke local smartcard loading in the vault, and subscribed to the wrong audio property event. |
| `45` `open-link-confirmation` | Added `--`, which Debian's `chromium` wrapper and Firefox ignore. v2 refuses any argument starting with `-` before anything runs. |
| `46` `mirage-qubes` | Decoded a clipboard format dom0 never sends, rejected valid 60 KB lines split across chunks, and capped qrexec control frames too tightly. |
| `27`, `28` `rust-vmm` | Zero-length operations panicked with `EINVAL`, overlapping copies inside one grant region corrupted data, whole regions were mapped for 16-byte accesses, and write-only mappings broke atomics. |
| `47`, `48` Mirage firewall | Duplicated the DNS-reply check from the existing patch `07` and conflicted with it. v2 keeps only the RNG change. |
| `49` ssh-agent | Moved key loading to a new service with no client or policy, breaking the only documented way to add keys. |

## Am I affected?

| Project | Check |
|---|---|
| Alpine template | In dom0, `qvm-ls --raw-data -O NAME,TEMPLATE \| grep -i alpine` |
| Gentoo template | In dom0, `qvm-ls --raw-data -O NAME,TEMPLATE \| grep -i gentoo` |
| quBSD | On the FreeBSD host, check whether your quBSD checkout contains commit `7e92efc6` or older |
| qusal WireGuard | In `sys-wireguard`, `grep -i 'Endpoint' /etc/wireguard/wireguard.conf`. Anything other than `host:port` with a single port is suspect. In dom0, `qvm-firewall sys-wireguard list` should show one `accept` for your server only. |
| Whonix `onion-grater` | In `sys-whonix`, `ls /usr/local/etc/onion-grater-merger.d/ /etc/onion-grater-merger.d/` shows which extra profiles are on |
| Mirage unikernels | In dom0, `qvm-ls --raw-data -O NAME,KERNEL \| grep -i mirage` |

## Relation to earlier reports

Some of these projects appeared in earlier reports in this folder. [`44-LOW`](44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md) proposed the same `meta l4proto` firewall rule and a `replace-ips` guard; upstream `whonix-firewall` at `919cbd69` still has the old rule. [`52-MEDIUM`](52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md) covered other `kloak` issues. [`54-MEDIUM`](54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md) already withdrew the `mirage-qubes` clipboard claim, which matches this review. [`56-MEDIUM`](56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md) covered other `qusal` and `ansible-qubes` issues at the same commits. The patches here were made against current upstream `HEAD`; check for overlap with the earlier patches before sending either upstream.

## Refuted and downgraded claims

| Claim from the first pass | Outcome |
|---|---|
| `gentoo-minimal` NetVM is a firewall fail-open | **Refuted.** Without `vif-route-qubes`, downstream vifs never come up, so it fails closed. It is a packaging bug and is fixed in `29`. |
| `open-link-confirmation` lets `qvm-open-in-dvm --dispvm=attacker` pick the target qube | **Refuted.** The real `qvm-open-in-vm` rejects unknown options and makes no qrexec call. The earlier result came from a mock. |
| `qubes-mirage-ssh-agent` lets any client wipe or inject keys | **Refuted as a security issue.** The agent can't be used on Qubes 4.1 or later at all. |
| `qubes-miragevpn` fragment smuggling | Downgraded. A peer that matches the NAT tuple can send a normal packet anyway. |
| `qubes-mirage-dnshole` blocklist bypass through the NAT cache | Downgraded. Any client can query another resolver directly. |
| Whonix Workstation IPv6 leak to the Internet | Downgraded. The gateway rejects forwarding and unsolicited input. |
| `privleap` `StreamStdin` gives root commands to the wrong caller | Downgraded. No shipped config enables `StreamStdin`. |
| `onion-grater` default profile exposes onion services across qubes | Downgraded. Only opt-in profiles grant `ADD_ONION` and `DEL_ONION`. |
| `xen-vhost-frontend` panics have no cross-guest effect | **Refuted as stated.** One process serving several guests can deadlock or poison its global mutex. The project stays a non-shipped proof of concept. |

## What was not tested

No Alpine, Gentoo, Whonix or Kicksecure qube was booted. No live `sys-whonix`, real Tor daemon, FreeBSD jail, physical smartcard, or real managed-qube memory exhaustion was used. The Mirage patches were checked with a harness that compiles the real `.ml` files against stub modules; none was built with the Mirage toolchain or booted. The Wayland and legacy stubdomain patches were tested in sanitizer harnesses only.
