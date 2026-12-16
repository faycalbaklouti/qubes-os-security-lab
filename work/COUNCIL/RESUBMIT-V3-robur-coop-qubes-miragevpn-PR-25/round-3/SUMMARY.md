# Council RESUBMIT-V3-robur-coop-qubes-miragevpn-PR-25, round 3 (prose, robur-coop/qubes-miragevpn), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 21 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-robur-coop-qubes-miragevpn-PR-25/round-3/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", for example a UDP answer larger than the tunnel MTU"
- DELETE "Ping, small UDP, DNS and TCP work."
- REPLACE "In `ingest_public`, `Fragments.process` returns the reassembled packet, but the code binds it to `_packet` and passes the raw fragment to `Nat.of_ipv4`, so each fragment goes to NAT on its own and none of the reply reaches the client." WITH "`ingest_public` ignores the reassembled packet returned by `Fragments.process` and passes each raw fragment separately to NAT."
- REPLACE "This PR passes the reassembled packet to `Nat.of_ipv4`, the same way `add_vif` already does, and updates the hash of the reproducible build." WITH "Pass the reassembled packet to `Nat.of_ipv4`, as `add_vif` does, and update the reproducible build hash."
- REPLACE "the server capture shows the fragments leaving `tun0` and the client capture shows no reply." WITH "the captures show fragments leaving the server's `tun0` but no reply at the client."
- REPLACE "I built the tested source twice with the project's Dockerfile, both builds gave `d984370d...`, the value in `qubes-miragevpn.sha256` here;" WITH "Two builds of the tested source with the project's Dockerfile gave `d984370d...`, matching `qubes-miragevpn.sha256`."
- REPLACE "the test ran on the earlier two-commit version of this PR (`f9fcab55`), which has the same source tree as this commit." WITH "I tested the earlier two-commit version (`f9fcab55`), whose source tree matches this commit's."

### Reader

1. Client qubes miss UDP replies when they arrive through the VPN tunnel in IPv4 fragments. The fix makes the tunnel receive path use the reassembled packet for NAT, as the client-facing path already does.

2. Client qubes lose fragmented UDP replies because `ingest_public` passes individual fragments to NAT even after reassembly succeeds.

3. It passes the reassembled packet to `Nat.of_ipv4` and updates the reproducible build hash.

4. `Fragments.process` already returns the reassembled packet, and `add_vif` already uses it this way.

5. I'd check that incomplete fragments wait for reassembly, a complete packet reaches NAT exactly once, and unfragmented traffic still works. I'd also check that the build reproduces the new hash.

6. I would have skimmed: “Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the bare-metal test and the build, and no step was checked by hand.”

7. Yes. I'd want to see that fragmented replies reached the client qube after the fix and that ordinary traffic still worked.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-robur-coop-qubes-miragevpn-PR-25/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns how NAT handles packets arriving through the VPN tunnel. The change makes NAT use the packet produced by reassembly.

2. Not stated.

3. It passes the reassembled tunnel packet to NAT.

4. Not stated.

5. What packet does NAT receive today, and what happens to fragmented traffic as a result? I'd check that fragmented traffic works after the change and that unfragmented traffic still works.

6. None. I read the whole title.

7. Yes, if available. I'd look for a test showing the failure before the change and successful delivery of the same fragmented traffic afterward.
