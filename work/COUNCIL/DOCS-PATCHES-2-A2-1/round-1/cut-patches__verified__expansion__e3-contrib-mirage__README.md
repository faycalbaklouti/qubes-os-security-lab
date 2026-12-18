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

<details>
<summary>Review records</summary>

[`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-e3-contrib-mirage-review.md) and [`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-e3-contrib-mirage-review.md).

</details>

Three more repositories audited `CLEAN`: `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`. A candidate patch for `qubes-core-agent-linux-addon-bridge-device` was withdrawn. Both are recorded in the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md).

<details>
<summary>Base commits and changes</summary>

### `qubes-mirage-firewall.patch`

`mirage/qubes-mirage-firewall` at `1c582c82f6da`.

Enforces the DNS address and port 53 when `specialtarget=dns` is combined with `proto=`, drops forwarding between clients while keeping the replies of an OpenBSD-like NetVM, reads rules across QubesDB gaps, keeps the secondary DNS `10.139.1.2`, cleans up disconnected VIFs and their NAT, validates dotted VM names and tags in Salt, and updates `qubes-firewall.sha256` (`00b588cb...`).

### `qubes-app-split-git.patch`

`QubesOS-contrib/qubes-app-split-git` at `12fd1451d527`.

Verifies advertised tags during `list()`, rejects revoked or expired keys through `gpgv --status-fd=1`, fixes `git.Fetch` without a trailing newline, resolves physical repository paths before `GIT_CEILING_DIRECTORIES`, supports `+` in repository names and dotted, `@dispvm:` and `uuid:` targets, and runs on Python 3.14+.

### `qubes-tunnel.patch`

`QubesOS-contrib/qubes-tunnel` at `30854921e7d4`.

Ports the firewall and DNS hooks to the `nftables` of Qubes 4.2 and 4.3: stock `qubes-tunnel` failed closed on 4.3, with `0` packets leaked. The patch uses positive `meta skgid qtunnel` and `meta mark 51820` `output` rules before `oifname "eth0" drop`, and rejects IPv4 DNS addresses with leading zeros (`010.8.000.1`). It adds a best-effort filter for OpenVPN hooks, includes and libraries (`tr -d '\000'`, `setenv opt`, a `setenv` allowlist, path-bearing `providers`, `pkcs11-providers`, `engine`, `bash -p`), and keeps `/run/qubes-tunnel` at `0750` (`RuntimeDirectoryPreserve=restart`).

### `qubes-core-admin-addon-bridge-device.patch`

`QubesOS-contrib/qubes-core-admin-addon-bridge-device` at `81eac87b53eb`.

Fixes a 6 s `qubesd` freeze at 100% CPU in `on_domain_pre_start`, switches to `async` / `await` and supports Qubes 4.3's `qubes.device_protocol`. Verified on clean `4.1`, `4.2` and `4.3.53`.

### `qubes-desktop-linux-i3-gaps.patch`

`QubesOS-contrib/qubes-desktop-linux-i3-gaps` at `96782d77aada`.

Reads `_QUBES_LABEL` in X11 format (`8`, `16` or `32`). Non-dom0 windows with custom or unknown labels (`>8`) get red borders (`#BD2727`) instead of dom0's (`#F5F5F5`). Passes Fedora 41 `rpmbuild -bb` (`--fuzz=0`).

### `qubes-remote-desktop.patch`

`QubesOS-contrib/qubes-remote-desktop` at `33777db8ca23`.

Passes `-localhost` to the Fedora TigerVNC `vncserver` and `x0vncserver` units, and adds `tigervnc-scraping-server` to `debian/control`.

### `qubes-qmenu.patch`

`QubesOS-contrib/qubes-qmenu` at `34afaa3527fe`.

Fixes `"No"` confirmations, the `test_qvm-pci` detach, the firewall `expire`, prefix matching, and `setxkbmap` layout checks. No security impact demonstrated.

### `qubes-qvm-screenshot-tool.patch`

`QubesOS-contrib/qubes-qvm-screenshot-tool` at `67c5c2fb5947`.

Reads `qvm-screenshot-lastaction.cfg` with `read -r`, supports dotted Qubes 4.3 VM names (`debian-12.1`), blocks `--vm --all` and fixes the upload exit status. No security impact demonstrated.

### `qubes-app-split-browser.patch`

`QubesOS-contrib/qubes-app-split-browser` at `3bf9c085c87d`.

Escapes the newlines of multi-line ternaries for `mawk`, adds `gawk` to `debian/control`, and initializes `cookies = []` when the X11 child exits early. No security impact demonstrated.

### `securedrop-workstation-keyring.patch`

`QubesOS-contrib/securedrop-workstation-keyring` at `2652d2fc9b29`.

Fixes the CI checks of `yum(-test).securedrop.org/.../r$releasever` across `main`, `staging` and `dev`, branch names with `/` in `scripts/build-rpm.sh`, `make prereqs`, and `mktemp` in `make rpmlint`. No security impact demonstrated.

</details>

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
