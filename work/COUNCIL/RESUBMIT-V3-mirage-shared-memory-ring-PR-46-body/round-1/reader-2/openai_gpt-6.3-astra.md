1. The PR adds a check on producer indices supplied by the peer in `Ring.Rpc`. It rejects values that cannot represent a valid ring state.

2. Not stated.

3. `Ring.Rpc` rejects impossible producer indices received from the peer.

4. Not stated.

5. What happens today when the peer supplies an impossible index? How does the check distinguish invalid indices from legitimate counter wraparound? What happens to outstanding requests when the check fails?

6. None. Only the title was visible.

7. Yes. I'd want to see the failure before the fix and confirm that valid wraparound still works. No “Testing and verification” section was visible.
