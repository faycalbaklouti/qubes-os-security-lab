# Tracker note: gentoo-minimal can't be a net qube, and the ebuild's /etc cleanup does nothing

Repository: QubesOS/qubes-gentoo, branch `release4.2` at `b166e17`, file `app-emulation/qubes-core-agent-linux/.qubes-core-agent-linux.ebuild.0`.

Status: not submitted. These two changes were part of QubesOS/qubes-gentoo#41 until 16 Dec 2026. Lane RESUBMIT-V3-gentoo narrowed that PR to the eclass security fix and moved them here. They are not security fixes, and no user report of either problem was found (2,000-issue qubes-issues dataset, this repository's 21 PRs). Non-security submissions are stopped (user, 14 Dec).

## What breaks

- A Gentoo template built with `USE="networking -network-manager"` (the gentoo-minimal setting) can't work as a net qube. The ebuild runs `install-netvm` and enables qubes-network, qubes-firewall, qubes-iptables and qubes-updates-proxy only under `network-manager`, and it pulls in nftables only there. A client qube behind such a net qube gets no traffic at all. That fails closed: nothing leaks.
- In `src_install`, the lines `${myopt} rm -r "$DESTDIR/etc/yum"*` (and the same for `dnf` and `init.d`) run `DESTDIR=...` as a command, and `$DESTDIR` is unset there. So `/etc/yum*`, `/etc/dnf*` and `/etc/init.d` from the Fedora-oriented Makefile stay installed. They are unused on Gentoo.

## How to see it

The 12 Dec end-to-end proof (bare-metal Qubes OS 4.3.2, the gentoo-minimal template as a client's net qube): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/README.md

| | stock gentoo-minimal (core-agent-linux 4.2.26) | with the ebuild change (4.2.38) |
|---|---|---|
| qubes-network, -iptables, -antispoof, -firewall | active, inactive, inactive, inactive | all active |
| client's vif in the net qube | DOWN | UP |
| pings to an allowed address | 0/3 | 3/3 |
| traffic to a blocked address | nothing passes at all | rejected, 0 packets leave the net qube |

## The patch

`TRACKER-NOTE-gentoo-net-qube.diff` (next to this note) is the old PR head's two ebuild commits, `e5176ef` and `e122cb9`:

- under `networking?`, add conntrack-tools and iproute2, and move nftables there;
- run `install-netvm` and enable or disable the five services under `networking`;
- set `ExecStart=/sbin/nft` in qubes-antispoof.service;
- replace the cleanup lines with `rm -rf "${ED}"/etc/yum* "${ED}"/etc/dnf* "${ED}"/etc/init.d || die`.

Gemini 4 Carbon wrote this code (lane L8-e2e-build-boot, RESUBMIT-ATTRIB). A Claude model has to rewrite it before it goes anywhere.

The maintainer would also need to regenerate and sign the package's Manifest and probably bump the revision so installed templates get the new dependencies. The change adds 8 packages to gentoo-minimal builds (proof above, `emerge --pretend`), and the build-ci family guide asks to keep minimal templates small. So it is a design question for fepitre more than a plain bug fix.

## If it is picked up

Open it as an issue first, describing the net qube use case, and ask fepitre whether gentoo-minimal should support it. Send the cleanup fix on its own: it is two lines and has no dependency question.
