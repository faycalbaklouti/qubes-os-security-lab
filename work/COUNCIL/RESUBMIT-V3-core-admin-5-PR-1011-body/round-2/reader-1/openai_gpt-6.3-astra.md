1. Two qubes sharing an IP on the same net qube can overwrite each other's firewall rules. This PR rejects the second start when it detects the conflict, but doesn't prevent all ways of creating one.

2. Starting the second qube replaces the first qube's firewall rules with the second's. Users who run a clone alongside its original can hit this because cloning typically preserves a manually set IP.

3. `qubesd` refuses to start a qube if another non-halted qube on the same net qube has a matching IPv4 or IPv6 address. This also applies to disposable starts and preload refills.

4. The net qube stores firewall rules by IP, so it can't keep separate rules for two qubes sharing that address. The text doesn't explain why the check runs only at startup.

5. I'd check whether simultaneous starts are common during autostart or disposable preloading, what happens when a preload refill is refused, and whether the same IP still works on different net qubes. I'd also ask whether the remaining conflict paths warrant a follow-up.

6. I would have skimmed these sentences:
   - “The error is "IP address already in use on <net qube>".”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.”

7. Yes. I'd want to see that the first qube's firewall rules remain intact after the rejected start, and whether the tests cover IPv6 and disposable preload refills.
