1. The reply explains how Qubes orders firewall and networking services during startup and shutdown. It distinguishes normal startup from a firewall startup failure, a later daemon crash, and the separate problem of stale firewall rules.

2. If the firewall fails to start, networking still enables forwarding. Users relying on a firewall qube can also have blocked traffic pass while older, less restrictive rules remain in effect for a qube's address.

3. Not stated. This is an explanation of existing behavior, not a proposed change.

4. Not stated.

5. There's nothing to merge here. I'd want to see a real shutdown test and IPv6 results before drawing broader conclusions about when blocked traffic can get through.

6. “Written with AI assistance (code reading and reply by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, review by GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I'd open the linked test results to see how the author checked for blocked packets during a daemon crash.
