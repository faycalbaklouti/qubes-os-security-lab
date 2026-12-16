1. Client qubes miss UDP replies when they arrive through the VPN tunnel in IPv4 fragments. The fix makes the tunnel receive path use the reassembled packet for NAT, as the client-facing path already does.

2. Client qubes lose fragmented UDP replies because `ingest_public` passes individual fragments to NAT even after reassembly succeeds.

3. It passes the reassembled packet to `Nat.of_ipv4` and updates the reproducible build hash.

4. `Fragments.process` already returns the reassembled packet, and `add_vif` already uses it this way.

5. I'd check that incomplete fragments wait for reassembly, a complete packet reaches NAT exactly once, and unfragmented traffic still works. I'd also check that the build reproduces the new hash.

6. I would have skimmed: “Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the bare-metal test and the build, and no step was checked by hand.”

7. Yes. I'd want to see that fragmented replies reached the client qube after the fix and that ordinary traffic still worked.
