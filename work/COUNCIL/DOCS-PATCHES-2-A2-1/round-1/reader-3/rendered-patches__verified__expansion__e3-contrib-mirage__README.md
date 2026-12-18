# Mirage firewall and `QubesOS-contrib` packages: 10 patches across 14 repositories

The opt-in Mirage firewall fix matters most. A DNS-only rule with `proto=` lets a client qube use that protocol on any address and port. The firewall also forwards traffic between clients. Two more patches fix unverified tag trust in `qubes-app-split-git` and broken `qubes-tunnel` firewall hooks on Qubes 4.2 and 4.3 with `nftables`. The other seven are smaller contrib fixes.

All 10 sit outside the Qubes security bulletin bar, in [advisory 57](../../../../advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md) (`0` QSBs).

## The patches

| Patch | What it fixes |
|---|---|
| [qubes-mirage-firewall.patch](qubes-mirage-firewall.patch) | A DNS rule with `proto=` allows that protocol everywhere, and client qubes can reach each other through the firewall |
| [qubes-app-split-git.patch](qubes-app-split-git.patch) | Lists unverified remote tags and accepts revoked or expired keys |
| [qubes-tunnel.patch](qubes-tunnel.patch) | The firewall and DNS hooks target legacy `iptables` chains, so the VPN qube fails closed on Qubes 4.3 |
| [qubes-core-admin-addon-bridge-device.patch](qubes-core-admin-addon-bridge-device.patch) | `qubesd` spins at 100% CPU for 6 s when a qube with a bridge starts, and the add-on doesn't work on Qubes 4.3 |
| [qubes-desktop-linux-i3-gaps.patch](qubes-desktop-linux-i3-gaps.patch) | i3 uses dom0's border colour for qubes with custom labels |
| [qubes-remote-desktop.patch](qubes-remote-desktop.patch) | The Fedora VNC units start the server without `-localhost` |
| [qubes-qmenu.patch](qubes-qmenu.patch) | "No" confirmations, PCI detach, the firewall `expire` option, prefix matching and keyboard layout checks |
| [qubes-qvm-screenshot-tool.patch](qubes-qvm-screenshot-tool.patch) | Dotted qube names fail, `--vm --all` is accepted, and the upload exit status is wrong |
| [qubes-app-split-browser.patch](qubes-app-split-browser.patch) | The scripts break under `mawk`, and an early X11 exit leaves `cookies` undefined |
| [securedrop-workstation-keyring.patch](securedrop-workstation-keyring.patch) | Repository checks in CI and two build scripts fail |

No security impact was demonstrated for the last four.

## Where they were sent

 On 18 December 2026:

| Item | State |
|---|---|
| [mirage/qubes-mirage-firewall#238](https://github.com/mirage/qubes-mirage-firewall/issues/238): the `proto=` bypass (point 1) and traffic between clients (point 2) | Open. The maintainer, palainp, fixed point 1 in [#243](https://github.com/mirage/qubes-mirage-firewall/pull/243) on 13 December, which is not merged yet. Point 2 isn't part of #243. |
| [#242](https://github.com/mirage/qubes-mirage-firewall/pull/242), this audit's own fix | Closed by this audit in favour of #243 and [#244](https://github.com/mirage/qubes-mirage-firewall/pull/244) |

#243 and #244 passed this audit's end-to-end tests on bare-metal Qubes OS 4.3.2 ([proof](../../../../proofs/mirage__qubes-mirage-firewall__243-244/README.md)). The other nine patches weren't filed upstream. Advisory 57 tracks these and related Mirage issues.

## How they were tested

Each patch applies with `git am --whitespace=error` to the upstream `HEAD` of 9 December 2026 ([manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)). Each test failed before (`exit=1`) and passed after patching (`exit=0`). They ran in containers and against the real source:

| Patch | Test |
|---|---|
| Mirage firewall | Two reproducible Xen unikernel builds (`00b588cb...`) and 22 OCaml scenarios |
| split-git | Real `git` and `gpgv` on Debian 13 and Fedora 42, 44 and 45 |
| qubes-tunnel | `nftables` in 4 namespaces, OpenVPN 2.6 and kernel WireGuard |
| bridge device | Real `qubes-core-admin` `4.1`, `4.2` and `4.3.53` |
| i3-gaps | Fedora 41 `rpmbuild -bb` with `--fuzz=0`, and ASan and UBSan under `Xvfb` |
| The others | TigerVNC, `setxkbmap`, `mawk` and `gawk` |

Two model families passed all 10 patches in the final review (`10/10 PASS`).

[collapsed: Review records]

Three more repositories audited `CLEAN`: `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`. A candidate patch for `qubes-core-agent-linux-addon-bridge-device` was withdrawn. Both are recorded in the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md).

[collapsed: Base commits and changes]

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
