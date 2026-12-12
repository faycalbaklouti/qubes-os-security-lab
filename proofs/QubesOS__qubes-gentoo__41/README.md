# End-to-End Proof: QubesOS/qubes-gentoo#41

PR head tested: `e122cb9e8a275d43650d4383d6d5c4b396b425f0` (3 PGP-signed commits on `release4.2` base `b166e1731e5b38e12c57035559d253662f65448b`)

## Environment

- Bare-metal Qubes OS 4.3.2 dom0 (`Xen 4.19.6`, kernel `6.18.66-2.qubes.fc41.x86_64`, KSM off)
- Official Gentoo minimal template: `qubes-template-gentoo-minimal-4.2.0-202311241320.noarch.rpm` (`default/linux/amd64/17.1/systemd` split-usr profile, `USE="networking -network-manager"`)
- Packages built from PR #41 head `e122cb9e8a27` against real Qubes-signed Git tags (`v4.2.18` and `v4.2.38`): `app-emulation/qubes-utils-4.2.18` and `app-emulation/qubes-core-agent-linux-4.2.38` (`PYTHON_COMPAT` widened to `python3_{10..11}` only for the 2023 template portage eclass; Portage automatically pulled in `net-firewall/conntrack-tools-1.4.7-r1` and `net-firewall/nftables-1.0.8-r2` from the updated `networking?` `RDEPEND`). Note: versions before `4.2.35` (such as `4.2.26` shipped in the 2023 template) also imported `python-daemon`, which upstream removed in `qubes-core-agent-linux` `367b4f3e`.

## Results

### Part 1: `eclass/qubes.eclass` signed-tag & rollback checks

| `qubes_verify_sources_git` scenario (real Qubes-signed `qubes-core-agent-linux` tags) | Stock `release4.2` (`b166e17`) | PR #41 (`e122cb9`) |
|---|---|---|
| Genuine Qubes-signed tag `v4.2.38` | `rc=0` (accepted) | `rc=0` (accepted) |
| Unsigned tag `v4.99.0` pointing at older signed `v4.2.26` commit | `rc=0` (accepted rollback) | `rc=1` (`Tag header mismatch for v4.99.0 (got '')!`) |
| `refs/tags/v4.2.38` overwritten to point at older genuine signed tag object `v4.2.26` | `rc=0` (accepted rollback; earlier 1-commit draft `6a364048` also `rc=0`) | `rc=1` (`Tag header mismatch for v4.2.38 (got 'v4.2.26')!`) |
| Live `*9999` mode (`EGIT_COMMIT=HEAD`) on signed `v4.2.38` commit vs unsigned commit | Signed `rc=0` / unsigned `rc=1` | Signed `rc=0` / unsigned `rc=1` |

### Part 2: Bare-metal 3-qube NetVM firewall test (`client -> gentoo-netvm -> uplink`)

Client firewall rules: `accept dsthost=203.0.113.9/32`, then `drop` (blocked probe target: `198.51.100.7`).

| NetVM template (`USE="networking -network-manager"`) | `qubes-network` / `iptables` / `antispoof` / `firewall` | Client `vif` in NetVM | Blocked `198.51.100.7` leaving NetVM | Allowed `203.0.113.9` (`ping -c3`) |
|---|---|---|---|---|
| Stock `gentoo-minimal` (`b166e17` ebuild) | `active inactive inactive inactive` (`nft` & `vif-route-qubes` missing) | `DOWN` | `0` packets (all traffic broken) | `0/3` received (`100% packet loss`) |
| PR #41 `e122cb9` (`qubes-core-agent-linux-4.2.38`) | `active active active active` (`ExecStart=/sbin/nft`) | `UP` | `0` packets (`icmp admin-prohibited`, `curl` exit `7`) | `3/3` received (`0% packet loss`, `0.70 ms` avg) |

## Scope Not Covered

Tested on the shipped Gentoo `17.1` split-usr `gentoo-minimal` profile; a merged-usr `23.0` Gentoo template was not separately booted (`/sbin/nft` resolves on both split-usr and merged-usr Gentoo layouts). In `QubesOS/qubes-gentoo`, `qubes-core-agent-linux-4.2.{37,38}.ebuild` are symlinks to `.qubes-core-agent-linux.ebuild.0`, so merging requires the maintainer to regenerate and PGP-sign `app-emulation/qubes-core-agent-linux/Manifest` (and optionally add a `-r1` revision bump so existing installs pick up the new `RDEPEND` without `--changed-deps`).

## Raw Logs

- `e2e-live-gentoo-netvm.log`
- `e2e-chroot-eclass-and-build.log`
- `maintainer-review.md`
