1. Two qubes running on the same net qube can share a manually set IP address. Starting the second qube replaces the first qube's firewall rules, allowing traffic the first qube was configured to block.

2. Users who clone a qube with a manually set IP and run both copies at once can lose firewall protection on the original. In the reported test, three pings left the net qube despite the original's drop rule.

3. The linked PR prevents a qube from starting or connecting if another running qube already uses the same IP on that net qube. Halted qubes can still share an address.

4. The net qube stores firewall rules by IP address, so it cannot distinguish the two qubes' rules. Checking for conflicts when a qube starts or connects preserves the intended behavior of `qvm-clone`.

5. I'd check whether simultaneous starts can both pass the conflict check, whether reconnecting a running qube triggers the same check, and whether the original's firewall rules remain effective after a rejected start. I'd also verify that the clone can start once the original stops.

6. I would have skimmed these sentences:
   - “`qvm-clone` copying the IP is expected.”
   - “Workaround: run the qubes one at a time, or give the clone a different IP before starting it (untested).”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section here. I'd open the linked proof to check that the fix preserves the original's firewall rules and still permits sequential use of the same address.
