# qubes-gentoo#41, earlier three-commit version: the tag check refused moved tags, and a Gentoo net qube passed traffic again

The eclass change of this version made the tag check of the overlay refuse tags that point at an older signed release, and the stock check accepted such a tag. Its ebuild changes made a Gentoo template work as a net qube: with the stock ebuild, the qube firewall services didn't start and no traffic passed. The tests ran in a chroot and live on bare-metal Qubes OS 4.3.2. Both parts' raw logs are listed under [Files](#files).

The tag check is the security part. Whoever controls the Git server that a Gentoo template build fetches from can point a release tag at an older Qubes-signed release, and Portage then builds the older code under the requested version ([QubesOS/qubes-issues#11387](https://github.com/QubesOS/qubes-issues/issues/11387)). That needs no signing key, only the server. The precondition is a Gentoo template built from the overlay, which is a community template. This record calls the check directly. The stock check accepted an unsigned tag on an older signed commit, and the PR refused it. The PR also refused a release tag moved to an older signed tag object. That case ran on stock only in the later record, where full Portage builds of `qubes-gui-common` show the stock check accepting it.

Pull request: [QubesOS/qubes-gentoo#41](https://github.com/QubesOS/qubes-gentoo/pull/41), open on 18 December 2026, base `release4.2`. This page covers head `e122cb9e8a275d43650d4383d6d5c4b396b425f0`. The pull request now has one commit at head `8e8fd610` ("qubes.eclass: check the signed release name on HEAD"), which changes only `eclass/qubes.eclass`. The ebuild changes tested in Part 2 are no longer in it. The current version has its own record: [QubesOS__qubes-gentoo__41-tagcheck-20261216](../QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md).

## Part 1: `eclass/qubes.eclass` signed-tag and rollback checks

The checks call `qubes_verify_sources_git` with real Qubes-signed `qubes-core-agent-linux` tags.

| Scenario | Stock | PR #41 |
|---|---|---|
| Genuine Qubes-signed tag `v4.2.38` | `rc=0`, accepted | `rc=0`, accepted |
| Unsigned tag `v4.99.0` on the older signed `v4.2.26` commit | `rc=0`, accepted rollback | `rc=1`, tag header mismatch |
| Tag `v4.2.38` moved to the older genuine signed tag object `v4.2.26` | not in the log for stock; the earlier 1-commit draft `6a364048` returned `rc=0` (accepted rollback) | `rc=1`, tag header mismatch |
| Live `*9999` mode on a signed and on an unsigned commit | signed `rc=0` / unsigned `rc=1` | signed `rc=0` / unsigned `rc=1` |

Stock is `release4.2` at `b166e17`, and PR #41 is head `e122cb9`. The moved tag is `refs/tags/v4.2.38`, overwritten to point at the older genuine signed tag object `v4.2.26`. The live mode uses `EGIT_COMMIT=HEAD`, on the signed `v4.2.38` commit and on an unsigned commit. The two refusals print `Tag header mismatch for v4.99.0 (got '')!` and `Tag header mismatch for v4.2.38 (got 'v4.2.26')!`.

The four cases, from the log of Part 1:

```text
--- Case A: Genuine Qubes-signed release tag v4.2.38 ---
[stock-b166e17] tag=v4.2.38 -> rc=0 | gpg: inserting ownertrust of 6
[revised-pr41] tag=v4.2.38 -> rc=0 | 
--- Case B: Rollback via unsigned tag v4.99.0 pointing at older signed v4.2.26 commit ---
[stock-b166e17] tag=v4.99.0 -> rc=0 | 
[revised-pr41] tag=v4.99.0 -> rc=1 | DIE: Tag header mismatch for v4.99.0 (got '')!
--- Case C: Rollback via refs/tags/v4.2.38 overwritten to point at older genuine signed tag object v4.2.26 ---
[old-pr-6a364048] tag=v4.2.38 -> rc=0 | 
[revised-pr41] tag=v4.2.38 -> rc=1 | DIE: Tag header mismatch for v4.2.38 (got 'v4.2.26')!
--- Case D: Live *9999 ebuild mode (EGIT_COMMIT=HEAD on signed commit v4.2.38 vs unsigned commit) ---
[revised-pr41-HEAD-signed] tag=HEAD -> rc=0 | 
[revised-pr41-HEAD-unsigned] tag=HEAD -> rc=1 | DIE: Signature verification failed for HEAD!
```

The later record has the stock run of a moved tag: its case `obj` points `v4.2.5` at the signed `v4.2.2` tag object, and the stock eclass accepted it.

## Part 2: bare-metal 3-qube firewall test (`client -> gentoo-netvm -> uplink`)

A client qube uses the Gentoo qube as its net qube. The client firewall rules are `accept dsthost=203.0.113.9/32`, then `drop`, and the blocked probe target is `198.51.100.7`. The Gentoo template uses `USE="networking -network-manager"`.

| Check | Stock ebuild | PR #41 |
|---|---|---|
| the four firewall services | 1 of 4 active | 4 of 4 active |
| client `vif` in the net qube | `DOWN` | `UP` |
| blocked `198.51.100.7` leaving the net qube | `0` packets (all traffic broken) | `0` packets (rejected) |
| allowed `203.0.113.9` (`ping -c3`) | `0/3` received | `3/3` received |

The stock template is `gentoo-minimal` (`b166e17` ebuild), and PR #41 is `e122cb9` with `qubes-core-agent-linux-4.2.38`. The four services are `qubes-network` / `iptables` / `antispoof` / `firewall`. They were `active inactive inactive inactive` with the stock ebuild, because `nft` & `vif-route-qubes` were missing, and `active active active active` with the PR (`ExecStart=/sbin/nft`). With the PR, the blocked probe got `icmp admin-prohibited`, and `curl` exited with `7`. The allowed ping had `100% packet loss` with stock, and `0% packet loss` and `0.70 ms` avg with the PR.

## Environment

- Bare-metal Qubes OS 4.3.2 dom0: `Xen 4.19.6`, kernel `6.18.66-2.qubes.fc41.x86_64`.
- KSM was off in dom0, so it doesn't affect the ping times above.
- Official Gentoo minimal template: `qubes-template-gentoo-minimal-4.2.0-202311241320.noarch.rpm` (`default/linux/amd64/17.1/systemd` split-usr profile, `USE="networking -network-manager"`).
- Packages built from PR #41 head `e122cb9e8a27` against real Qubes-signed Git tags (`v4.2.18` and `v4.2.38`): `app-emulation/qubes-utils-4.2.18` and `app-emulation/qubes-core-agent-linux-4.2.38`. `PYTHON_COMPAT` was widened to `python3_{10..11}` only for the 2023 template portage eclass. Portage pulled in `net-firewall/conntrack-tools-1.4.7-r1` and `net-firewall/nftables-1.0.8-r2` from the updated `networking?` `RDEPEND` by itself.
- Versions before `4.2.35` (such as `4.2.26` shipped in the 2023 template) also imported `python-daemon`, which upstream removed in `qubes-core-agent-linux` `367b4f3e`.
- The tested head had 3 PGP-signed commits on the `release4.2` base `b166e1731e5b38e12c57035559d253662f65448b`.

## Not covered

- A merged-usr `23.0` Gentoo template was not booted separately. The tests used the shipped Gentoo `17.1` split-usr `gentoo-minimal` profile, and `/sbin/nft` resolves on both split-usr and merged-usr Gentoo layouts.
- In `QubesOS/qubes-gentoo`, `qubes-core-agent-linux-4.2.{37,38}.ebuild` are symlinks to `.qubes-core-agent-linux.ebuild.0`. So merging the ebuild changes of the tested head required the maintainer to regenerate and PGP-sign `app-emulation/qubes-core-agent-linux/Manifest`. An optional `-r1` revision bump would let existing installs pick up the new `RDEPEND` without `--changed-deps`.

## Files

- [`e2e-chroot-eclass-and-build.log`](e2e-chroot-eclass-and-build.log): Part 1 and the package builds.
- [`e2e-live-gentoo-netvm.log`](e2e-live-gentoo-netvm.log): Part 2, the live net qube test with the packet captures.
- [`maintainer-review.md`](maintainer-review.md): the pre-review of the earlier one-commit draft `6a364048`, which led to this version.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, and the summary written for the pull request.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
