1. This concerns how NAT handles packets arriving through the VPN tunnel. The change makes NAT use the packet produced by reassembly.

2. Not stated.

3. It passes the reassembled tunnel packet to NAT.

4. Not stated.

5. What packet does NAT receive today, and what happens to fragmented traffic as a result? I'd check that fragmented traffic works after the change and that unfragmented traffic still works.

6. None. I read the whole title.

7. Yes, if available. I'd look for a test showing the failure before the change and successful delivery of the same fragmented traffic afterward.
