Affects 4.3.

I reproduced the race on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53). A net qube keeps the firewall rules for an IP address after the qube using it stops or moves to another net qube. Those rules apply to the next qube to connect with that address until qubes-firewall replaces them. The atomic replacement can come after that qube's interface is up. The old rules can be less strict than the current ones. The user may have tightened the rules while the qube was halted or behind another net qube, or the address may now belong to a qube with stricter rules. Packets the current rules block can then pass through the net qube. Software in the sending qube, malicious or not, need only control its own traffic.

In one test, a qube moved to another net qube, got stricter rules there (with a `dsthost=` rule) and moved back. With a 2.5-second DNS lookup for that rule, 262 packets to blocked destinations passed through the net qube over 2.42 seconds. With a lookup of about 0.1 seconds, none did in five runs.

See QubesOS/qubes-core-admin#1042 for the proposed fix, its limits and the test logs.

Written with AI assistance (reproduction by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
