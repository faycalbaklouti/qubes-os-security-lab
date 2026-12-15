# EXP-U40: checked and clean (or explained), with evidence

Everything here held up, or differs between templates for a reason that opens nothing. Findings are in `finding-NN/`; open items and gaps are in `SUMMARY.md`.

Hosts and tiers used below: `perf2bm` = bare-metal Qubes OS 4.3.2, KSM off, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` (qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, xen 4.19.6-7). `e2e1-lab2` = standing nested Qubes OS 4.3.2 lab, KSM on at L0, dom0 boot_id `c9003412-a75d-4e74-b4a9-3f31cef0422d`. `u40` = this lane's nested lab on aws3, KSM on at L0, dom0 boot_id `886f147c-9531-40e7-b432-b67147a3ed14`.

## 1. Debian packaging of qubes-core-agent-linux carries the same code as Fedora

Compared file by file: the official `qubes-core-agent*` 4.3.48-1+deb13u1 packages (signed Qubes R4.3 trixie repository) against the official `qubes-core-agent*-4.3.48-1.fc44` RPMs.

| What | Result |
|---|---|
| Shared paths | 305 |
| Shared paths with different content | 98, all text files whose only difference is the first line: Fedora's build rewrites `#!/bin/sh` to `#!/usr/bin/sh` (brp-mangle-shebangs). No script, Python module, nft file or unit file differs beyond that line. Compiled binaries differ (toolchains). |
| Debian-only files | apt hooks, the Qubes archive keyrings, `pam-configs/su.qubes`, `needrestart` and `extrepo` config, `sysctl.d/80-qubes.conf` (finding-03), drop-ins for Debian unit names (`cron`, `exim4`, `netfilter-persistent`, `anacron`). |
| Fedora-only files | the SELinux modules `qubes-misc.pp`, `qubes-qfile-unpacker.pp`, `qubes-xendriverdomain.pp` and their relabel units (section 6), dnf5 actions and proxy config, `/etc/pam.d/su.qubes`, `qubes-serial-login`. |
| `patches.debian/` applied by `series-debian-vm.conf` | only `01_add_anacron.patch` (adds `/var/spool/anacron` to the cron bind-dirs). |

So every code-level result proven on Fedora for this package applies to the same lines on Debian. What can differ is the distribution around that code; the live reruns test that. Debian 12 and Debian 13 get the same upstream versions of every core Qubes package from the R4.3 repository (`debian-12-repo-comparison.md`); only salt, xfwm4 and the trixie-only notification proxy differ.

## 2. Template-independent by construction (not rerun)

- EXP-U27 finding-01 (a temporary `expire=` rule survives suspend): `qubesagent/firewall.py` on `release4.3` has no expiry logic (`grep -n -i expire` returns nothing); dom0's qubes-core-admin decides expiry and rewrites QubesDB. The firewall qube's template can't change the result.
- File names over `qubes.OpenInVM`: `qubes-rpc/vm-file-editor.c` `get_filename()` replaces every byte outside `[0-9A-Za-z._-+@]` with `_` and rejects `/` before `qubes-open` sees the name, so hostile names reduce to the handler question (section 4).
- `qvm-copy` file names: checked twice with the same table, by the sender's `qubes-fs-tree-check` (which picks `qubes.Filecopy` or `qubes.Filecopy+allow-all-names`) and by the receiver's `qfile-unpacker`. The template-dependent part is the table itself: finding-01.

## 3. Firewall qube on Debian 13 (EXP-U6 walk, EXP-U6-01, EXP-U27-02), live on bare metal

Setup on `perf2bm` (`net_u40.py`): an uplink qube without netvm carrying the test addresses, a Debian 13 firewall qube and a Fedora 44 firewall qube in front of it, one client each with `accept dst4=203.0.113.10/32 proto=udp dstports=9999` then `drop`, `tcpdump` 4.99.6 in the uplink. Debian qubes are a clone of `debian-13-xfce` with the current R4.3 Qubes packages (`qubes-core-agent-networking 4.3.48-1+deb13u1`, `nftables 1.1.3-1`); Fedora qubes run `qubes-core-agent-networking-4.3.48-1.fc44`, `nftables-1.1.6-2.fc44`.

- **Ruleset walk:** `nft list ruleset` of the two firewall qubes is identical apart from per-client chain names and nft's output formatting (`net/walk-diff.txt`). Sysctl differences are explained below.
- **Enforcement:** in an 8-second probe, 0 forbidden packets from either client reached the uplink; 68 (Debian client) and 66 (Fedora client) allowed packets did.
- **EXP-U6-01 (`harden-network-interfaces` misses two IPv6 limits):** same on Debian. With the service on, `net.ipv6.max_hbh_length` and `net.ipv6.max_dst_opts_length` stay at 2147483647.
- **EXP-U27-02 (firewall qube forwards everything when `qubes-firewall` fails):** same on Debian, and the same fix works. Packets from the Debian client counted at the uplink (`net-counts.md`):

| Run | `qubes-firewall` / `qubes-network` / `ip_forward` | Forbidden UDP / TCP SYN | Allowed UDP |
|---|---|---|---|
| stock unit, nft failure injected for `qubes-firewall` | activating / active / 1, client table absent | 503 / 51, for 60 s until the repair | 511 |
| `Requires=qubes-firewall.service` drop-in (the EXP-U27 fix) in a template clone | activating / inactive / 0 | 0 / 0 | 7 |
| drop-in, normal boot | active / active / 1 | 0 / 0 | 252 |
| stock unit again | activating / active / 1 | 501 / 50 | 509 |

Sysctl differences between the two firewall qubes, and why they open nothing:

| Setting | Fedora 44 | Debian 13 | Source | Effect |
|---|---|---|---|---|
| IPv4 `send_redirects` (all, default, eth0) | 0 | 1 | Fedora: `/usr/lib/sysctl.d/50-libreswan.conf` from `libreswan-minimal` ("We disable redirects for XFRM/IPsec"); Debian: kernel default | Each client has its own point-to-point `vif`, so traffic never leaves through the interface it came in on. |
| IPv4 `accept_redirects` (default, eth0) | 0 | 1 | same | With forwarding on, IPv4 needs `all` and the interface both set; `all` is 0 on both, so none are accepted. |
| IPv6 `accept_redirects` (all, default, eth0) | 0 | 1 | same | IPv6 forwarding is 0 (IPv6 off by default), so the qube takes redirects for its own traffic only, and Linux accepts them only from the current first-hop router (sys-net), which already routes everything. With IPv6 on, forwarding is 1 and redirects are ignored. |
| IPv6 `drop_unsolicited_na` | 0 | 1 | Debian-only `80-qubes.conf` | finding-03 |

Qubes' own redirect settings live only in the opt-in `81-qubes.conf.optional`, on both distributions.

## 4. Open in qube (EXP-U12) on Debian 13, live on bare metal

`openinvm_u40.py`: a Fedora source qube sends each file with `qvm-open-in-vm` to a target qube with a GUI session; the target's new processes and a marker file are recorded. Markers are removed before each case.

| File (option) | Fedora 44 Xfce | Debian 13 Xfce, stock | Debian 13 Xfce, PR #715 `qubes-open` |
|---|---|---|---|
| `report.desktop` (`--view-only`) | Exec ran | **Exec ran** (EXP-U12-01) | refused, zenity "Unable to handle mimetype" |
| `report2.desktop` (edit) | Exec ran | **Exec ran** | refused |
| `REPORT.DESKTOP`, `report.kdelnk` | `xfce4-panel --add=launcher`, no exec | same | refused |
| `report.theme` | `xfce4-panel --add=launcher`, no exec | same | still `xfce4-panel --add=launcher`, no exec (see SUMMARY) |
| `app.flatpakref` | geany | mousepad | mousepad |
| `tool.sh` | geany | vim in a terminal, not executed | not run |
| `hello.txt` | geany | mousepad | mousepad |
| `doc.pdf` | atril | atril | not run |
| `pic.png` | ristretto | firefox-esr | not run |

The same PR #715 `qubes-open` (sha256 `fff967ec…`) in a Fedora 44 target gives the same column: `.desktop`, `.DESKTOP` and `.kdelnk` refused, `report.theme` still handed to `xfce4-panel --add=launcher` (`reruns/openinvm/fedora-44-xfce.log`, second run).

Default handlers of the other templates (from the inventories, `difference-tables.md`): `debian-13` (GNOME) opens `.desktop`, `.kdelnk`, `.theme`, `.sh` and `.flatpakref` in GNOME Text Editor, `.deb`/`.rpm` in GNOME Software's local-file installer, `.iso`/`.img`/AppImage in `gnome-disk-image-mounter`, PDF in LibreOffice Draw. `fedora-44-minimal` hands every type to `qvm-open-in-dvm`. None of these runs code from the file; opening untrusted files in a disposable is the designed use, and what a disposable's own kernel or viewer does with a disk image stays in that disposable.

## 5. qrexec client hang (EXP-U21-01) on Debian, live on bare metal

Same on both: `qrexec-client-vm` (Debian `qubes-core-qrexec 4.3.15-1+deb13u1`, Fedora `qubes-core-qrexec-vm-4.3.15-1.fc44`) whose reader went away and whose remote qube was then killed is still in `poll` 90 s later, with no exit status.

## 6. Mandatory access control around Qubes services

`misc_u40.py unpacker`, live on bare metal, during a 400 MB `qvm-copy`:

| Receiving template | LSM | `qfile-unpacker` context | Received file label |
|---|---|---|---|
| fedora-44-xfce | SELinux enforcing | `unconfined_u:unconfined_r:qubes_qfile_unpacker_t` | `qubes_unpacked_file_t` |
| debian-13 (clone of debian-13-xfce) | AppArmor (16 enforcing profiles, none for Qubes) | `unconfined` | none |
| fedora-44-minimal (inventory) | none: no `selinux` feature on the template, so no `selinux=1` on the kernel line, although `qubes-core-agent-selinux` and `selinux-policy-targeted` are installed and `/etc/selinux/config` says permissive | not confined | |
| debian-13-minimal (inventory) | no AppArmor package, no `apparmor` feature | not confined | |

The SELinux module is defence in depth for a parser fed by another qube; no bug in `qfile-unpacker` is shown, and Debian and minimal templates simply don't have the extra layer. Debian templates get AppArmor through the template's `apparmor` feature (`apparmor=1 security=apparmor`), full Fedora templates SELinux through `selinux` (`selinux=1 security=selinux`); the minimal templates carry neither.

## 7. Inventory differences that don't open anything

| Area | Fedora | Debian | Why it doesn't open anything |
|---|---|---|---|
| Qubes RPC services | 49 + 16 entries | 46 + 16, same content apart from the first line of scripts | The three extra Fedora entries (`qubes.SyncAppMenus`, `qubes.UpdateAppMenusFor`, `qubes.RemoveAppMenusFor`) come from `qubes-desktop-linux-common` and `qubes-menus` for GUI-domain use; the default policy only targets dom0. |
| Passwordless root | `/etc/sudoers.d/qubes`, `00-qubes-allow-all.rules`, `/etc/pam.d/su.qubes` | same two Qubes files, `pam-configs/su.qubes` | Same policy. `passwd -S`: Debian's `user` has an empty password (`NP`), Fedora's is locked; root locked on both. Only reachable from inside the qube or from dom0's `xl console`. |
| Firewall tools | nftables 1.1.6, `iptables-nft` | nftables 1.1.3, no `iptables` binary | Qubes' rules are nft only (identical files, and every rule file of the PRs below parses with 1.1.3). Matters only for forum guides that call `iptables`. |
| DNS in the qube | `systemd-resolved` (5 listening sockets in total) | none (1 listening socket, the updates-proxy forwarder) | Templates have no network; net qubes read the resolver configuration either way. |
| Kernel hardening sysctls | `ptrace_scope` 0, `suid_dumpable` 2 | `ptrace_scope` 1, `suid_dumpable` 0 | Only inside one qube, where the user already has root. |
| Repositories | RPM Fusion and Google Chrome repo files in the lab's base `fedora-44-xfce` | `extrepo` with offline data (QubesOS/qubes-issues#9758), nothing enabled; Qubes security-testing commented out in the packaged `qubes-r4.list` (fresh `debian-13`) | The base `debian-13-xfce` of the lab image had security-testing enabled by whoever built the image, not by the package. |

## 8. Our open qubes-core-agent-linux pull requests as Debian packages

Each PR head cherry-picked onto `release4.3` and built with `dpkg-buildpackage -b` in a Debian trixie container with the Qubes R4.3 repository: all 11 builds (stock + 10 PRs) succeeded (`poc/pr-debs/BUILT.txt`, logs in `poc/pr-debs/logs/`). Live checks on bare metal (`perf2bm`) installed each PR build's whole `qubes-core-agent` family in a clone of the Debian template, checked every changed file against the PR's hash, and booted a Debian firewall qube or app qubes from it:

| PR | What the Debian check showed |
|---|---|
| #703 `qubes.ConnectUDP` | installs; `qvm-connect-udp 1053:<qube>:53` answered 20 of 20 datagrams; port 5353, denied by policy, was refused (`qubes.ConnectUDP+5353 was refused`). |
| #705 drop unsolicited forwarding | `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-nmhook` match the PR; all rule files parse with nft 1.1.3; firewall qube active; 0 forbidden, 68 allowed. |
| #709 `mount-dirs.sh` | matches the PR; `qubes-mount-dirs` active on boot (Debian's `/bin/sh` is dash), `/rw`, `/home`, `/usr/local` mounted; 0 forbidden, 68 allowed. |
| #710 `qubes-ipv6-disabled.nft` | all three changed files match; `table ip6 qbs-filter` loaded with both chains at policy drop; 0 forbidden, 68 allowed. |
| #711 port-53 conntrack flush | `qubes-setup-dnat-to-ns` matches; `dnat-dns` rules for both Qubes DNS addresses present; 0 forbidden, 68 allowed. |
| #715 `qubes-open` refuses desktop entries | refuses `.desktop`, `.DESKTOP`, `.kdelnk` on Debian as on Fedora; see SUMMARY for `.theme`. |
| #704, #714 (`qubesagent/firewall.py`), #707 (autostart drop-in), #712 (Arch only) | build only; the changed files are the same Python and config files on both distributions. |

## 9. Flatpak and GNOME Software in templates (template side)

Live on `e2e1-lab2`, in clones of `debian-13-xfce` and `fedora-44-xfce` with GNOME Software and Flatpak installed from the distribution repositories through the updates proxy (Debian: `gnome-software 48.3-2`, the same version the `debian-13` GNOME template ships, `flatpak 1.16.6-1~deb13u4`; Fedora: `gnome-software-50.4-2.fc44`, `flatpak-1.18.6-1.fc44`, the versions `fedora-44-gnome` gets).

- **No route around the updates proxy:** without proxy settings, `flatpak remote-add` fails ("Could not resolve hostname") and `curl --noproxy '*'` gets nothing, also after adding a default route. With `all_proxy=http://127.0.0.1:8082/` Flathub works. Flatpak doesn't pick up the proxy by itself (QubesOS/qubes-issues#6393, open).
- **The updates proxy forwards any host** (`curl -x http://127.0.0.1:8082/ https://www.example.org/` gives 200), as the documentation says ("does not filter traffic").
- **OSTree signatures are enforced in the template:** Flathub's remote is added with `gpg-verify=true` and `gpg-verify-summary=true`; a local repository signed with the imported key installs; one signed with another key fails ("public key not found"); an unsigned one fails ("no summary signatures found").
- **Menu entries are filtered by dom0:** `qubes.GetAppmenus` sends Flatpak entries (it sources `/etc/profile`, so the Flatpak export directories are included) with `Exec` rewritten to `qubes-desktop-run`. dom0's `receive.py` created the benign Probe1 entry with dom0's own `Exec=qvm-run ... qubes.StartApp+org.u40.Probe1` and `Categories=Utility;X-Qubes-VM;`, and dropped the hostile Probe2 entry (a name with `$(id)`, backticks, `;` and non-ASCII, `%VMNAME%` in the comment, `Screensaver;X-Qubes-VM;Settings;NotACategory;`, an absolute icon path, `../../` in `StartupWMClass`) entirely, by both sync paths.
- **Starting a Flatpak entry from the menu path:** `qubes.StartApp+org.u40.Probe1` in an app qube runs `flatpak run` for the app (it then stops at the missing runtime, because the probes were installed with `--no-deps`).
