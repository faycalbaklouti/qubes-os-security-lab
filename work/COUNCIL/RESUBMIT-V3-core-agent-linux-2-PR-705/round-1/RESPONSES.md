# RESUBMIT-V3-core-agent-linux-2-PR-705 round 1 (plan): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique (GPT 6.3 Astra, blocks submission, 5 blocking
points). The critic chose A with the applied-settings lookup kept.

## BLOCKING

1. `nmcli connection show` reads the stored profile, not the applied connection. **Accepted.** `nmcli device
   modify` changes the applied connection without touching the profile and raises a `reapply` event, so the two can
   differ exactly on an event the hook handles. The hook keeps `GetAppliedConnection` over D-Bus (python3-dbus is
   already used by qubes-setup-dnat-to-ns, which this hook calls), written as a short `python3 -c` that prints the
   two methods; the shell around it is what gets smaller (no PATH change, no interface-name check, no `|| :` that
   hides `ip` errors).
2. The exceptions are broader than the policy. **Rejected, with reasons; recorded as intended.** Bridges in group 0
   are created by software inside the qube (Docker, Podman, libvirt, LXC); nftables can't tell their role, and
   QubesOS/qubes-issues#8222 is the Docker case that broke when such traffic was dropped. Narrowing by name would
   be a denylist of runtimes. Group 3 covers both families when either method is shared: the hotspot interface is a
   LAN the user chose to share; IPv6 forwarding in the qube is on only when Qubes IPv6 is on for it. Both stay as in
   the posted commit (the brief keeps the behaviour), and the body names them.
3. No integration test in qubes-core-admin. **Rejected for this PR.** That is another repository and another PR;
   the posted PR had none and no maintainer asked for one. openQA already ran this change (bot comment updated 16
   Dec 05:00 UTC, build 202612152256-devel): the new failures are the PDF converter and USB proxy tests, none in the
   network suites. The forward chain lines are the same in this rewrite; the hook is what changes, and it is tested
   end to end below.
4. The live run. **Partly accepted.** Repeated on RPMs built from v4.3.48 plus this commit, in a throwaway
   fedora-44-xfce template on bare-metal Qubes OS 4.3.2: the published IPv4 cases (uplink to inner interface, second
   NIC and bridge: forwarded on stock, dropped with the fix; still forwarded: bridge to uplink, downstream qube to
   uplink, a `custom-forward` rule, NetworkManager shared connection), with ping replies and per-rule counters as
   the observable (the published destination capture read 0 everywhere, so it is not used), and the hotspot group
   through up, `nmcli device modify` (reapply to `ipv4.method auto`, back to group 0) and down. Not added: a Debian
   package run, real Docker, IPv6 traffic; listed as not covered.
5. One fold. **Accepted**: bold fold first, then plain folds for before, after, regression and unit/CI.

## NON-BLOCKING

- Chain order kept; trailing `counter` kept (it counts what the new policy drops, which the proof reads).
- Group 3 ownership: a comment in qubes-nmhook says what group 3 means; the hook only moves interfaces between 0
  and 3. `/bin/sh` kept; the DNS and updates-proxy part unchanged.
- Symptom wording, issue references (fully qualified QubesOS/qubes-issues#3644 and #8222), compatibility-cost
  sentence: taken into FACTS.md and the commit message.
- B's defects (trailer, `Fixes:`, bare #N): the new commit has none.

## Decision

A with the applied connection read over D-Bus. Text option 1 with folds per run.
