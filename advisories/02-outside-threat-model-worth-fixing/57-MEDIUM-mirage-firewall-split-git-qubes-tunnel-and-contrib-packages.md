# Mirage firewall: a DNS-only rule with `proto=` lets a client qube send that protocol anywhere, plus fixes for `qubes-app-split-git`, `qubes-tunnel` and seven more contrib packages (10 patches across 14 repositories)

The opt-in Mirage firewall allowed non-DNS traffic under a DNS-only rule. A hand-typed rule that combines `specialtarget=dns` with `proto=udp` or `proto=tcp` allowed all UDP or TCP traffic of the client qube to any address and port, instead of DNS on port 53 only. The firewall also forwarded packets between client qubes that share it. If you use the Mirage firewall, replace such a rule with plain `accept specialtarget=dns`, or move the affected client qubes to `sys-firewall`. The other nine patches fix opt-in `QubesOS-contrib` packages.

The rule bypass is a security bug for users of the opt-in Mirage firewall. A compromised client qube behind it, whose dom0 firewall rules allow only DNS through such a rule, can send that protocol to any address and port. That breaks the outgoing restriction the user set in dom0. It was shown live with the real firewall unikernel booted as a PVH qube in a copy of Qubes OS 4.3.2 under KVM. 5 of 5 non-DNS UDP packets left through the uplink before the fix, and 0 of 5 after it. This report is here because Qubes OS doesn't ship the third-party Mirage firewall unikernel. The maintainer, palainp, wrote his own fix on 13 December 2026. It passed this audit's end-to-end test on bare metal and isn't merged yet.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for the Mirage firewall, `qubes-app-split-git` and `qubes-tunnel`, LOW for the other seven |
| Threat model | Outside: opt-in third-party unikernel and `QubesOS-contrib` packages, none installed by default |
| Shown by | The Mirage bypass live in a booted unikernel. The rest in containers and source-bound harnesses. |
| Fix | 10 patches in this repository; for the Mirage firewall, the maintainer's own pull requests |
| Upstream | Mirage [#238][i238] and [#239][i239] open, with the maintainer's fixes [#243][pr243] and [#244][pr244] not merged yet ([details](#fix-and-upstream)) |
| Workaround | Use plain `accept specialtarget=dns`, or `sys-firewall` |

## What to do

The Mirage firewall: run `qvm-ls --raw-data -O NAME,KERNEL | grep mirage` in dom0. You are affected if you installed `qubes-mirage-firewall` (`<= 0.9.6`) yourself, and either several client qubes share that firewall, or a client qube has a hand-typed rule that combines `specialtarget=dns` with `proto=udp` or `proto=tcp` (see `qvm-firewall <vm> list`). As a workaround, move affected client qubes to `sys-firewall` (`qvm-prefs <vm> netvm sys-firewall`), or replace `accept specialtarget=dns proto=udp` with `accept specialtarget=dns`.

To check a rebuilt firewall, build `dist/qubes-firewall.xen` (`sha256` `00b588cbdaa426a702e8e81aa7c61512c95f14c373de5beec6f193f1dd39772a`) and boot the Mirage firewall qube. From a client qube with `accept specialtarget=dns proto=udp` and `drop`, DNS should work, while `nc -u -w 2 8.8.8.8 4444` and pings to the IPs of sibling client qubes fail.

`qubes-app-split-git`: you are affected only if you installed `qubes-split-git` yourself (`test -x /etc/qubes-rpc/git.Fetch -o -x /usr/bin/git-remote-qrexec`). As a workaround, pin explicit repository names in the dom0 qrexec policy (`git.List+myrepo` and `git.Fetch+myrepo`), remove expired or revoked keys from your split-git keyring, and apply [`qubes-app-split-git.patch`][p-git]. To check the fix, `QREXEC_SERVICE_ARGUMENT=.. /etc/qubes-rpc/git.List` should exit `1` with no output, and `git fetch` should succeed on valid signed tags while rejecting revoked or expired keys.

`qubes-tunnel`: check `rpm -q qubes-tunnel` or `dpkg -l qubes-tunnel` in your VPN qube. Stock `qubes-tunnel` (`<= 1.4.6`) isn't published for Qubes 4.3, and it fails closed on the `nftables` templates of Qubes 4.2 and 4.3. To deploy the fix, apply [`qubes-tunnel.patch`][p-tunnel], and set `FwMark = 51820` in `qtunnel.conf` when you use `10_wg.example`. Then `sudo nft list table ip qubes-tunnel`, `sudo nft list chain ip qubes dnat-dns` and `ls -ld /run/qubes-tunnel` should show `eth0` rules that fail closed, a validated DNAT to the VPN's DNS, and no credential or configuration files in `/tmp`. The profile filter is best effort: review any profile from an untrusted VPN provider before using it, with or without the patch.

The other contrib packages: only `qubes-split-browser` and `securedrop-workstation-keyring` are published in the Qubes 4.3 contrib repository, and neither has a runtime security defect on standard Qubes 4.3 installations. For a Fedora qube with `qubes-remote-desktop` installed by hand and the input firewall opened, apply [`qubes-remote-desktop.patch`][p-rd] and check that `ss -tln | grep ':590'` lists only `127.0.0.1` and `[::1]`.

## Which packages Qubes OS 4.3 users have

Eight of the ten patched packages aren't published in the official Qubes OS 4.3 contrib repository. A Qubes 4.3 user has those eight only if they built or installed them by hand.

| Package | Published in the Qubes contrib repository |
|---|---|
| `qubes-mirage-firewall` | No: a third-party unikernel, downloaded or built by hand, for every release |
| `qubes-app-split-browser` (`qubes-split-browser`) | Yes in 4.3 (Fedora 42 and 43, 44 in testing, and Debian), 4.2 and 4.1 |
| `securedrop-workstation-keyring` | Yes in 4.3 and 4.2 (dom0), no in 4.1 |
| `qubes-app-split-git` (`qubes-split-git`) | No in 4.3, testing only in 4.2 (Fedora 37 to 40), yes in 4.1 |
| `qubes-tunnel` | No in 4.3, testing only in 4.2 (Fedora 37 and 38, Debian 11 and 12 pool), yes in 4.1 |
| `qubes-core-admin-addon-bridge-device`, `qubes-desktop-linux-i3-gaps`, `qubes-remote-desktop`, `qubes-qmenu`, `qubes-qvm-screenshot-tool` | No in 4.3 or 4.2, last published in 4.1, which is end of life |

Three more contrib repositories, `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`, were audited and need no patches. One candidate patch, `qubes-core-agent-linux-addon-bridge-device.patch`, was withdrawn as cosmetic only ([withdrawals](../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md)).

## The ten patches

### `qubes-mirage-firewall` (MEDIUM)

Upstream base: `1c582c82f6da`. Hand-typed `qvm-firewall` rules that combine `specialtarget=dns` with `proto=udp` or `proto=tcp` allowed all UDP or TCP traffic, respectively, to any IP and port, instead of the Qubes DNS servers on port 53. Mirage also forwarded packets between sibling client qubes, ignored rules after gaps in their numbering in QubesDB, hit an assertion when both VIFs of an HVM disappeared together, left inbound NAT entries active when a client disconnected, and passed unvalidated release output of a disposable into dom0 shell commands in the Salt installer.

The patch enforces the DNS destination and port 53. It always drops traffic between clients, while keeping the replies to clients of a net qube in the OpenBSD-like setup. It reads rules across numbering gaps, cleans up disconnected VIFs and inbound NAT mappings, validates dotted qube names and release tags in Salt, and updates `qubes-firewall.sha256`.

Shown by: the reproducible Xen unikernel was built twice in the round-2 review, with the same hash `00b588cb...`. `ocamlformat 0.27.0` is clean, and a Salt Jinja2 and YAML test and a 22-scenario OCaml pipeline test (`dune -warn-error +A`) with stand-in network, XenStore and QubesDB modules fail before the fix and pass after. The DNS bypass was then shown live in [Trace 51][t51] on 10 December 2026. An isolated copy of Qubes OS 4.3.2 (Xen 4.19.6) under KVM booted the real `qubes_firewall.xen` as a PVH qube between `sys-net` and a client qube with `accept specialtarget=dns proto=udp` and `drop`, and `tcpdump` ran in `sys-net` on the uplink VIF of the firewall. Unpatched `1c582c8` forwarded 5 of 5 non-DNS packets to the uplink. Patched, it forwarded 0 of 5 and still answered 3 of 3 DNS queries. With an explicit allow rule as a control, 5 of 5 went through, so the patch doesn't just break UDP forwarding. The copy was a snapshot of 3 December 2026 and wasn't updated before the run. Patch: [`qubes-mirage-firewall.patch`](../../patches/verified/expansion/e3-contrib-mirage/qubes-mirage-firewall.patch).

### `qubes-app-split-git` (MEDIUM)

Upstream (`12fd1451d527`) failed every ordinary fetch, because `git-remote-qrexec` sent 40-byte object IDs without a newline to `read` under `set -e`. A source qube allowed to answer `git.List` could also re-label objects already in the client's `GIT_DIR` under a forged tag name, without triggering `fetch`. `gpgv` accepted tags signed by revoked or expired keys and subkeys, and `git.List+..` or symlinked directories that aren't repositories escaped `~/QubesGit/`.

The patch verifies advertised tags during listing, skipping historical tags that can't be verified in `list_head_only=0` mode. It checks `gpgv --status-fd=1` to reject revoked and expired keys, fixes the reads of `git.Fetch` without a newline, and resolves physical repository paths before it sets `GIT_CEILING_DIRECTORIES`. It supports merge commits, empty trees, histories of more than 1,000 commits, Python 3.14, repository names with `+` (`gtk+`), and dotted, `@dispvm:` and `uuid:` targets.

Shown by: end-to-end container tests with real `git`, `gpg`, `gpgv` and `gpgv2` on Debian 13 (`dash`) and Fedora 42 (`bash`), over a simulated qrexec. 4 of 4 signed tags were fetched, forgeries and revoked or expired keys were refused, and `shellcheck` is clean. Patch: [`qubes-app-split-git.patch`][p-git].

### `qubes-tunnel` (MEDIUM)

On Qubes 4.2 and 4.3, which use `nftables`, unpatched `qubes-tunnel` (`30854921e7d4`) failed closed, with 0 packets leaving outside or inside the tunnel, because its scripts targeted legacy `iptables` chains. Its filtering of OpenVPN profiles also missed `--option`, quoted names, UTF-8 BOMs, nested `config` files, more script hooks such as `route-up`, `setenv opt <hook>` prefixes, `setenv BASH_ENV`, `PATH` and `LD_PRELOAD` overrides, and shared objects loaded through `providers` or `pkcs11-providers`. On the legacy `iptables` path (for example `iptables` 1.8.7), a pushed DNS IP with leading zeros (010&#46;8&#46;000&#46;1) was read as octal.

The patch ports the firewall and DNS scripts to the Qubes `nftables`. It uses positive `meta skgid qtunnel` and `meta mark 51820` `output` rules before `oifname "eth0" drop`, plus `--mark 51820` on legacy `iptables`. It rejects IPv4 octets with leading zeros. It removes known script-hook, include and library-loading directives: `--option`, quotes and backslashes, a UTF-8 BOM, lines split by NUL, `setenv opt`, non-allowlisted `setenv` such as `LD_PRELOAD`, `config`, `tls-crypt-v2-verify` and, for later OpenVPN releases, `dns-updown`, `providers` and `pkcs11-providers` with a path, `engine`, and `BASH_ENV` through `bash -p`. The filter is best effort, and untrusted profiles still need review. Runtime files go to `/run/qubes-tunnel` with mode `0750` and `RuntimeDirectoryPreserve=restart`.

Shown by: a lab of 4 Linux `unshare -n` namespaces with the stock Qubes 4.3 `qubes-ipv4.nft` and `qubes-ipv6.nft`, real `nft`, real `openvpn` and real kernel `wireguard`, plus probes with hostile profiles in real OpenVPN. Profile code runs as root before the patch and is blocked after it, and ordinary profile lines are kept. The probes cover the spellings listed above, not every OpenVPN option. `engine` is filtered from reading the source only, because the test images have OpenSSL engine support compiled out. Patch: [`qubes-tunnel.patch`][p-tunnel].

### The seven LOW patches

`qubes-core-admin-addon-bridge-device` (`81eac87b53eb`): If a backend qube didn't publish an assigned bridge within 6 seconds of a qube start, `on_domain_pre_start` ran `continue` without sleeping and froze `qubesd` at 100% CPU. The extension also failed to load on Python 3.11 and later (`@asyncio.coroutine`), and lacked support for the `qubes.device_protocol` API of Qubes 4.3. The patch breaks cleanly on timeout, moves to `async` and `await`, supports the startup and detach flows of `device_protocol` in R4.1, R4.2 and R4.3, validates paired IPv4 `ip` and `netmask` options, and reads `<mac address=...>` in `generate_unused_mac`.

`qubes-desktop-linux-i3-gaps` (`96782d77aada`): Qubes windows with a custom label (`index > 8`, created through `admin.label.Create`) or without a valid label were drawn with the border colour of dom0 (`#F5F5F5`). The patch reads `_QUBES_LABEL` in its real X11 property format (`8`, `16` or `32` bits), and draws windows of qubes other than dom0 with unknown labels in red (`#BD2727`), keeping dom0 and all standard Qubes label colours (`1..8`).

`qubes-remote-desktop` (`33777db8ca23`): On Fedora qubes, `qubes-vncserver@.service` (`-SecurityTypes=None`) and `qubes-x0vncserver@.service` lacked `-localhost` and listened on `0.0.0.0:5901` and `0.0.0.0:5900` instead of localhost for `qubes.ConnectTCP`. The default Qubes firewall rules inside the qube block outside access unless opened, and Debian already defaulted to localhost. The patch adds `-localhost` to both units, and `tigervnc-scraping-server` to `debian/control`.

`qubes-qmenu` (`34afaa3527fe`): Functional fixes, with no security impact demonstrated: "No" answers were ignored when editing `default_kernel` and `memory`, `test_qvm-pci` broke PCI detach, `expire` wiped firewall rule arguments, and names with a common prefix were misparsed (`Firefox` against `Firefox ESR`, USB `2-1` against `2-1.2`). Keyboard layout changes now validate `$LAYOUT` (no leading `-`) and run `setxkbmap '$LAYOUT'` without `--`.

`qubes-qvm-screenshot-tool` (`67c5c2fb5947`): Functional fixes, with no security impact demonstrated: `--lastdialog` broke on escaped quotes in `qvm-screenshot-lastaction.cfg`, ImageMagick was required even without edit mode, XDG Pictures failed for accounts other than `user`, uploads exited `1`, and `--vm` arguments weren't validated. The patch reads plain qube names with `read -r`, allows the dotted qube names of Qubes 4.3 (`debian-12.1`) while blocking `--vm --all`, and fixes the exit status.

`qubes-app-split-browser` (`3bf9c085c87d`): Reliability fixes, with no security impact demonstrated: the patch escapes newlines of a multi-line ternary in `split-browser-bookmark-pretty` for `mawk`, and adds `gawk` to `debian/control`; standard Qubes Debian qubes already pull in `gawk` through `qubes-core-agent`. It also initialises `cookies = []` in `x11-unoverride-redirect` when a child exits early.

`securedrop-workstation-keyring` (`2652d2fc9b29`): Build and CI fixes, with no security impact demonstrated and the installed RPM contents unchanged. The patch fixes `matrix.qubes_release` and checks `yum(-test).securedrop.org/.../r$releasever` in CI, so CI passes across the `main`, `staging` and `dev` branches of the upstream `freedomofpress/securedrop-workstation-keyring`, which `QubesOS-contrib` mirrors as `main`, while hard-coded Fedora URLs fail. It fixes a missing `[` in `make prereqs`, uses `mktemp` in `make rpmlint`, and replaces `{{branch}}` literally in `scripts/build-rpm.sh`, so branch names with `/` now build; names with `+` already worked and still do, and newline values were already rejected. 2 of the 5 keys in `sd-qubes-builder/*.asc` expired in 2026.

How these were shown, in the same order:

- tests against the real `qubes-core-admin` `4.1`, `4.2` and `4.3.53`: `get_extensions()`, the startup lifecycle, device listing and detach;
- a full Fedora 41 `rpmbuild -bb` (`--fuzz=0`, all 6 RPMs), plus an ASan and UBSan build of `i3-gaps 4.18.1` on a real `Xvfb` with `libxcb`, reading the rendered title-bar pixels;
- the real Fedora 41 TigerVNC `vncserver` and `x0vncserver` under `Xvfb`, checked with `ss -tln`;
- functional runs of `qmenu-al`, `qmenu-dm` and `qmenu-vm`, plus the real `setxkbmap` under `Xvfb` confirming the active layout `de`;
- functional runs of the screenshot script with dotted names (`debian-12.1`, `my.vm`), `--lastdialog`, a missing ImageMagick and the rejected `--vm --all`;
- real `mawk` and `gawk` on UTF-8 bookmarks, plus a real `Xvfb` and `python3-xcffib` test of the early exit;
- real `make prereqs` and `rpmlint`, `scripts/build-rpm.sh`, and `rpmbuild` with `rpm2cpio` across `main`, `staging`, `dev` and the broken `f37`.

The patches are in [`patches/verified/expansion/e3-contrib-mirage/`](../../patches/verified/expansion/e3-contrib-mirage/README.md): [`bridge-device`](../../patches/verified/expansion/e3-contrib-mirage/qubes-core-admin-addon-bridge-device.patch), [`i3-gaps`](../../patches/verified/expansion/e3-contrib-mirage/qubes-desktop-linux-i3-gaps.patch), [`remote-desktop`][p-rd], [`qmenu`](../../patches/verified/expansion/e3-contrib-mirage/qubes-qmenu.patch), [`qvm-screenshot-tool`](../../patches/verified/expansion/e3-contrib-mirage/qubes-qvm-screenshot-tool.patch), [`split-browser`](../../patches/verified/expansion/e3-contrib-mirage/qubes-app-split-browser.patch) and [`securedrop-workstation-keyring`](../../patches/verified/expansion/e3-contrib-mirage/securedrop-workstation-keyring.patch).

## How it was shown

All 10 patches apply cleanly with `git am --whitespace=error` onto fresh `--no-hardlinks` clones of `origin/HEAD`. Apart from Trace 51 and the later bare-metal test of the maintainer's Mirage fixes, all tests ran in isolated Linux containers and source-bound harnesses on the build host, not in dom0 or a booted Qubes OS 4.3.2 qube. `qubes-mirage-firewall` was built reproducibly as a Xen unikernel (`dist/qubes-firewall.xen`) and tested through its real OCaml forwarding modules with stand-in network, XenStore and QubesDB adapters. `qubes-app-split-git` ran real `git` and `gpgv` across a simulated `qrexec-client-vm` pipe. `qubes-core-admin-addon-bridge-device` ran against the real Python code of `qubes-core-admin` 4.1, 4.2 and 4.3, with in-memory stand-ins for QubesDB and libvirt XML; the 4.3 part ran on a clean `v4.3.53` export of `qubes-core-admin`.

The test scripts won't run unchanged elsewhere: only the lab host has the container images and cached upstream tarballs they need. The test logs are in the lab run directory and aren't published.

The 14 repositories are `mirage/qubes-mirage-firewall` and 13 `QubesOS-contrib` repositories from the [manifest of 9 December](../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). They complete the audit of `204/204` official, Whonix, Kicksecure, contrib and Mirage repositories, which with `34/34` community repositories makes `238/238`. Ten got a patch and three are clean, and one cosmetic patch was withdrawn.

## Fix and upstream

The ten patches are in [`patches/verified/expansion/e3-contrib-mirage/`](../../patches/verified/expansion/e3-contrib-mirage/README.md). The later Mirage diffs for the OpenBSD-like net qube and `shared-memory-ring`, `07` and `08`, are in [`full-tcb-20261210`](../../patches/verified/full-tcb-20261210/README.md), with [an audit note](../../docs/mirage-firewall-openbsd-flip-audit.md).

| Item | State on 17 December 2026 |
|---|---|
| [`mirage/qubes-mirage-firewall#238`][i238], the `proto=` bypass (point 1) and traffic between clients (point 2) | Open. palainp fixed point 1 in [`#243`][pr243] on 13 December. Point 2 isn't part of `#243`. |
| [`mirage/qubes-mirage-firewall#239`][i239], `drop dsthost=` rules skipped when the DNS lookup fails | Open. palainp fixed points 1 and 2 in [`#244`][pr244] on 13 December. |
| `#243` and `#244` | Not merged. Both passed this audit's end-to-end tests on bare-metal Qubes OS 4.3.2 with KSM off, each against current `main` and both merged on top of it ([proof](../../proofs/mirage__qubes-mirage-firewall__243-244/README.md)). |
| [`mirage/qubes-mirage-firewall#242`][pr242], this audit's own fix for `#238` and `#239` | Closed by this audit in favour of `#243` and `#244` |
| [`mirage/qubes-mirage-firewall#241`](https://github.com/mirage/qubes-mirage-firewall/pull/241), the NAT source-port fix (`my_nat` with `Mirage_crypto_rng` instead of the unseeded `Random`) | Merged on 13 December |
| [`mirage/shared-memory-ring#45`](https://github.com/mirage/shared-memory-ring/issues/45), an impossible producer index of the peer crashes the firewall | Closed as completed on 16 December |

The other contrib patches weren't filed upstream.

## Code execution

None of these bugs gives control of the instruction pointer: the Mirage firewall is memory-safe OCaml, and the rest are shell, Python and configuration files. No separate proof covers this page.

<details>
<summary>Review records</summary>

Both final reviews gave 10 of 10 PASS. [`anthropic/claude-fable-5-2`](../../verification/verified-patches/expansion/reviews/fable-5-2-e3-contrib-mirage-review.md) withdrew the refuted round-1 claims, verified two reproducible builds of the Mirage unikernel (`00b588cb...`) and `split-git` on Python 3.14 and 3.15, caught 5 more OpenVPN 2.6 hook and library directives in round 2, and provided the tested filter fixup for `qubes-tunnel`. [`google/gemini-4-carbon`](../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e3-contrib-mirage-review.md) passed all 10 across fresh clones, 22 OCaml scenarios, WireGuard `FwMark 51820`, a clean `v4.3.53` `qubes-core-admin` and a Fedora 41 `rpmbuild -bb`. The [expansion ledger](../../verification/verified-patches/expansion/README.md) lists every step. The refuted round-1 claims and the withdrawn `qubes-core-agent-linux-addon-bridge-device` patch are in the [coverage ledger](../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md), which the audit called `WITHDRAWN_E3.md`.

</details>

[i238]: https://github.com/mirage/qubes-mirage-firewall/issues/238
[i239]: https://github.com/mirage/qubes-mirage-firewall/issues/239
[pr243]: https://github.com/mirage/qubes-mirage-firewall/pull/243
[pr244]: https://github.com/mirage/qubes-mirage-firewall/pull/244
[pr242]: https://github.com/mirage/qubes-mirage-firewall/pull/242
[t51]: ../../traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt
[p-git]: ../../patches/verified/expansion/e3-contrib-mirage/qubes-app-split-git.patch
[p-tunnel]: ../../patches/verified/expansion/e3-contrib-mirage/qubes-tunnel.patch
[p-rd]: ../../patches/verified/expansion/e3-contrib-mirage/qubes-remote-desktop.patch

Models used: finding and patches not recorded, patch review and the `qubes-tunnel` fixup by Claude Fable 5.2, verification by Gemini 4 Carbon, end-to-end tests not recorded, text by Claude Opus 5.5.
