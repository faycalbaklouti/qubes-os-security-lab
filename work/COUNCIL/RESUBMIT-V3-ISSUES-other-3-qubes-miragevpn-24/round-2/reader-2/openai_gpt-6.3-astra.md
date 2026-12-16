1. Client qubes don't receive UDP replies that arrive through the VPN tunnel as IPv4 fragments. The issue concerns incoming replies.

2. Client qubes lose fragmented IPv4 UDP replies from the tunnel.

3. Not stated.

4. Not stated.

5. Where are the fragments dropped? I'd check that the fix delivers fragmented replies and that ordinary UDP replies still work.

6. None.

7. Yes. I'd want to see the same fragmented reply reach the client after the fix. No testing section is visible here.
