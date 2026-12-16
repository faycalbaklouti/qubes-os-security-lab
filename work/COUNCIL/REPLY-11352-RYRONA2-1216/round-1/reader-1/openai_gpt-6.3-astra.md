1. The reply explains how Qubes orders firewall and network startup and shutdown. It distinguishes a firewall startup failure from a crash after the firewall is ready, and identifies a separate case where older rules still apply.

2. If the firewall fails to start, forwarding still comes on. A qube relying on that firewall can lose its intended restrictions. A qube can also temporarily inherit less restrictive rules left over for its address.

3. Not stated. The reply describes existing behavior and test results.

4. Not stated. No fix is proposed.

5. I'd ask whether IPv6 behaves the same way and whether a real shutdown confirms that forwarding stops before the firewall tables disappear.

6. “Written with AI assistance (code reading and reply by Claude Opus 5.5, review by GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I'd open the linked tests to see how the author checked for blocked packets getting through after a crash.
