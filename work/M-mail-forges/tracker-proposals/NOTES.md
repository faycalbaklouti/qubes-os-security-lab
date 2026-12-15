# Proposed tracker corrections from the lane M end-to-end tests (12 Dec 2026)

All of these come from live runs on bare-metal Qubes OS 4.3.2. Proof: `proof/devuan-allinone/` and `proof/alpine-qports/` in this lane dir.

## docs/community-devuan-template-audit.md

1. Row 6 and the Trace 64 summary compare "5 of 5 leaked before" (daemon stopped cleanly) with "0 of 5 after" (daemon killed with SIGKILL). On the same template build, both stock and patched packages leak 5/5 after a clean stop and 0/5 after SIGKILL. The patch only changes the "qubes-network (re)started while qubes-firewall isn't running" case: stock 5/5 leaked, patched 0/5 (forwarding refused). Reword to that.
2. Hardening step 1 says the script "moves APT to `https://deb.devuan.org/merged`". That host doesn't serve HTTPS for its own name (all 18 round-robin addresses checked; certificate names are the individual mirrors), so `apt-get update` fails afterwards (exit 100). Replace `07-devuan-harden-existing-template.sh` with `tracker-proposals/07-devuan-harden-existing-template-v2.sh` (uses `https://mirrors.dotsrc.org/devuan/merged`, the mirror the template already ships with), and replace patch `05` with `proof/devuan-allinone/patches/v2-0001-builder-devuan-...patch` (drops the `deb.devuan.org` mirror; stock already has `-security`, so only `-updates` is new).
3. The "/home lacks nosuid,nodev" part: a running stock AppVM already has `/home` mounted `rw,nosuid,nodev` (Qubes mount scripts). Only `/rw` lacks `nodev`.

## advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-...md

1. Item 1 (git-remote-qubes): now live-confirmed. Add the end-to-end evidence tier.
2. Item 7 (`qubes-vm-core` OpenRC firewall, patch `39`): mark the patch withdrawn. It fails `abuild verify` on Alpine 3.25, `qubes-iptables` still fails (`/sbin/nft` check in the upstream helper), and `qubes-core-netvm` points at a missing `network-proxy-setup`. Keep the finding (the stock services don't work) as functional, unsupported role.
3. Item 18 (input proxy): the BusyBox `sed` / `qubes.Inputumouse` statement is refuted on the real template (GNU sed 4.10 is installed; the stock request is `qubes.InputMouse`). The confirmed problem is the missing device argument and keyboard+mouse devices offered only as `qubes.InputMouse`. Replace patch `40` with `proof/alpine-qports/patches/v2-0001-qubes-input-proxy-...patch` (same code, corrected message).
4. Patch `39` v3 in the tracker should also get a note that it was withdrawn upstream.
