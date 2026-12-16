# RESUBMIT-V3-core-agent-linux-2-PR-705-body round 1 (prose, cut-only): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. The draft was written by prose_writer.py (model claude-opus-5-5)
from PR-705/FACTS.md; I moved the `Fixes` line below the folds and added the disclosure sentence before the round.
Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. The title doesn't change, so it wasn't
part of the round.

## Cuts (11 applied)

All 11 taken. The cut of the list "a VPN tunnel, a second NIC, a container bridge" and of "such as Docker, Podman or
libvirt" removes examples, not facts: the first sentence still says "any interface that isn't a vif", and the decisive
lines show the tunnel-like interface, the second NIC and the bridge. The behaviour change (custom-forward rule for new
connections from the uplink, including a published container port) and the bridge limit stay visible.

## Restored facts or words changed after the cut

None. The final body is cut-body-r1.md byte for byte (PR-705/body.md).

## Reader answers

- Answer 5 (an uplink on a group-0 bridge, IPv4-only sharing and IPv6, the group after sharing stops, existing
  custom-forward rules and return traffic): the bridge case is the visible limit; the group after sharing stops is in
  the fold (3 -> 0 after `nmcli device modify` and after down); the custom-forward rule and return traffic are in the
  fold (custom-forward 4/4, established replies in every passing case). Sharing one family admits both: stated in the
  body ("shares IPv4 or IPv6").
- Answer 6 (skimmed: qubes-firewall sentence, disclosure): the qubes-firewall sentence is the second half of the cause
  HW42 described on the issue; it stays. The disclosure always stays.
- Answer 7 (which configurations were tested): the testing fold lists them and what wasn't run.
