# PLAN: QubesOS/qubes-core-agent-linux#705 (bring to the 15 Dec standard)

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The posted commit 64d6fd7d was written by Gemini 4 Carbon
(RESUBMIT-ATTRIB), so every changed line is written again here.

## Problem

In net qubes and VPN or proxy qubes, new packets that arrive on an uplink (eth0, a physical NIC, a tunnel) are
forwarded to any other non-vif interface: wired to Wi-Fi in sys-net, eth0 to a tunnel or a container bridge.
`ip qubes` forward has `policy accept` and drops only traffic towards vifs, and `ip qubes-firewall` forward accepts
`iifname != "vif*"` (QubesOS/qubes-issues#11320). HW42 on the issue: forwarding between such interfaces "should not
be the default", the fix must keep container bridges (#3644) and NetworkManager hotspots (#8222) working, and a
later-priority drop table doesn't work because accept only ends the current base chain (his comment of 3 Dec).

## Code: options

A. The posted behaviour, written again and smaller. In `chain forward` of qubes-ipv4.nft and qubes-ipv6.nft:
   `policy drop`, and after the existing rules accept new forwarding only from vifs (group 2), from NetworkManager
   hotspots (group 3) and from bridges in group 0 (Docker, Podman, libvirt, LXC). qubes-nmhook puts an interface
   into group 3 while its NetworkManager connection uses `method shared`, and back to 0 when it goes down or stops
   sharing. The posted hook does that with a 30-line Python D-Bus program in a heredoc, a PATH change and a check
   of the interface name; here it reads the method with `nmcli -g ipv4.method,ipv6.method connection show
   "$CONNECTION_UUID"` (the dispatcher sets that variable for these events), about 15 lines, no PATH change and no
   name check (the name comes from NetworkManager).
B. Keep the posted commit. Not allowed: written by Gemini 4 Carbon; also carries a tool Co-authored-by trailer,
   `Fixes:` with a colon and bare `#3644`/`#8222` that point at this repository.
C. Another design: per-interface forwarding sysctls like NetworkManager's own sharing, or a later-priority drop
   table. HW42 rejected both on the issue (another tool enabling forwarding leaves the uplink open; accept doesn't
   stop a later base chain).

Preferred: A. Group numbers follow the existing scheme (setup-ip: uplink group 1; vif-route-qubes: vifs group 2);
the hook only moves interfaces between 0 and 3, never the uplink or vifs. Behaviour change to state: unsolicited
forwarding from an uplink to any non-vif interface now needs a `custom-forward` rule (for example a published
container port reached from the upstream qube), which is the point of the change.

Tests: the repository has no fixture for the nft rule files or the dispatcher hook, and the posted PR had none; no
test commit. Proof end to end: rebuild the RPMs from v4.3.48 plus this commit, install them in a throwaway
fedora-44-xfce template and repeat the published run (uplink to inner interface, to second NIC and to a container
bridge: forwarded on stock, dropped with the fix; still forwarded: container to uplink, downstream qube to uplink, an
explicit custom-forward rule, a NetworkManager shared connection on a veth, whose group must go 0 -> 3 -> 0), plus
shellcheck and ./run-tests on the commit.

## Text: options

1. Short body for the package maintainer: what is forwarded today and why that's wrong (HW42's point), the cause in
   one sentence, the new default and what stays accepted, the one behaviour change (custom-forward rule needed);
   the bold Testing and verification fold; one plain fold with the decisive table rows; `Fixes
   QubesOS/qubes-issues#11320`; the AI disclosure sentence.
2. The commit body as the description: lacks the verification fold and names files in its first sentence.

Preferred: 1. Title unchanged: `network: drop unsolicited forwarding from uplinks by default [bug:mid]`.

## Decision (after the plan round)

To be filled from round 1.
