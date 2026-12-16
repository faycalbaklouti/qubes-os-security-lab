# PLAN: QubesOS/qubes-core-agent-linux#711 (bring to the 15 Dec standard)

Author: Claude Opus 5.5 (this lane, RESUBMIT-V3-core-agent-linux-2), 16 Dec 2026.

## Problem

A client qube keeps using the old DNS server after its net qube switches to another one (or loses all DNS servers):
NAT rules apply only to new connections, and `qubes-setup-dnat-to-ns` replaces the `dnat-dns` rules without touching
the conntrack entries of sockets that already sent to a Qubes DNS address (QubesOS/qubes-issues#11376). No person has
commented on the PR.

## Code: options

1. Ship commit d11c2dec (tree 326210b1) from lane RESUBMIT-CODE-core-agent-linux-w2b, written by Claude Fable 5.2
   (transcript /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/attempt-2/out.jsonl, turns of 14 Dec). In the owner,
   `install_firewall_rules()`, the only writer of `dnat-dns`: run nft with `subprocess.check_call()` instead of
   `os.execvp()`, then `conntrack -D` the UDP and TCP port 53 entries for each Qubes DNS address, output discarded
   and status ignored as `conntrack_drop()` in qubesagent/firewall.py does since d8fb3534. 1 file, +11 -1.
2. Keep the posted head 672cdac4 (Gemini 4 Carbon): 3 files, +263 -2, with a helper, an nft pipe, a branch for a
   missing conntrack binary, an unrelated change of the `dns` argument and a 225-line test file of mocked
   `subprocess` calls that restates the command lines. Not what a maintainer would carry, and written by a model
   that may not write submitted code.
3. Reuse `conntrack_drop()` from firewall.py. It deletes by source address for one client and lives in another
   program; it would need a new interface for a destination-and-port delete. More code, not less.

Preferred: option 1, reused unchanged. Its plan, patch and shape rounds ran under council RCALW2B-711; the item was
held only because its last shape round did not have verdicts from two families outside the author's. This lane runs
the shape round again on tree 326210b1 for that. No unit test: the script has no test fixture in this repository,
and a mocked-subprocess test only restates the command lines (C4.5); behaviour across qubes is shown live on
bare-metal Qubes OS 4.3.2 with built packages (proof folder of lane w2b, to publish from this lane). So no test commit
to split. The end-to-end proof was run on this exact tree and still holds.

## Text: options

1. Short body for the package maintainer: the symptom in user terms, the cause in one sentence, the change; the bold
   Testing and verification fold (built as shipped, released vs patched vs control, NetworkManager as trigger,
   Debian 13, what still works, not covered: Whonix, proof link); one plain fold with the decisive per-server counts;
   `Fixes QubesOS/qubes-issues#11376`; the one-sentence AI disclosure.
2. The commit body as the description. It is already short and its first sentence names no file; it lacks the
   verification fold, which the standard requires.

Preferred: option 1 from FACTS.md. Title becomes the new subject plus the tag:
`network: delete DNS conntrack entries when DNS servers change [bug:mid]` (title_file).

## Decision (after the plan round)

To be filled from round 1.
