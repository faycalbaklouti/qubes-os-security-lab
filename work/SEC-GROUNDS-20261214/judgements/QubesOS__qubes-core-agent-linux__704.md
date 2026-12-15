# QubesOS/qubes-core-agent-linux#704

firewall: fix port-range check and portless conntrack drop [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

These rules are enforced in the firewall qube, outside the client, so a compromised client should lose blocked access as soon as the rules change; with these bugs it keeps connections it opened before. In the bare-metal test below, the server still got 3300 bytes on the old TCP connection after the rules were tightened, and none with this PR.
