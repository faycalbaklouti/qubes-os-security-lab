1. Two qubes sharing an IP on the same net qube can overwrite each other's firewall rules. This change makes qubesd reject the second qube's startup when it detects the conflict.

2. Starting a second qube replaces the first qube's firewall rules for that IP. Users who run a clone alongside its original can hit this because cloning typically preserves a manually assigned IP.

3. At startup, qubesd checks for a matching IPv4 or IPv6 address on another non-halted qube using the same net qube. It refuses the start and reports which net qube has the conflict. This includes disposable refills.

4. The net qube stores firewall rules by IP, so preventing duplicate addresses there avoids the overwrite. Why the check runs only at startup is not stated.

5. Can simultaneous starts be serialized, or is the remaining race acceptable? What happens when a preloaded disposable refill fails repeatedly because its IP is taken? I'd also check that identical addresses on different net qubes still work.

6. I would have skimmed: “Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.”

7. Yes. I'd want to see that the first qube's firewall rules survive the rejected start, that IPv6 conflicts are covered, and that the second qube starts normally once the first shuts down.
