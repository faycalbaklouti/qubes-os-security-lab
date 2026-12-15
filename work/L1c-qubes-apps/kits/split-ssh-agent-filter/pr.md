Title: qubes.SshAgent: forward only list and sign requests

(Prepared only. Open this PR only if a maintainer answers the issue that a filter is wanted.)

A client qube connected to a shared agent can remove all keys, lock the agent with its own password, or add keys, because `qubes.SshAgent` passes the raw agent protocol through `socat`. The other clients of that agent then lose SSH access until the agent is restarted.

This replaces `socat` with `ssh-agent-filter`, a short Python script that forwards only `SSH2_AGENTC_REQUEST_IDENTITIES` (11), `SSH2_AGENTC_SIGN_REQUEST` (13) and the `session-bind@openssh.com` extension, and answers everything else with `SSH_AGENT_FAILURE`. Messages over 256 KiB (ssh-agent's own limit) end the connection. Keys loaded inside the vault, including PKCS#11 ones, are still used through sign requests; clients just can't load or unload them.

Fixes QubesOS/qubes-issues#ISSUE

Testing: in a Fedora 44 container (OpenSSH 10.2p1), two clients reach the agent through `qubes.SshAgent`. Without the change, `ssh-add -D` and `ssh-add -x` from one client empty and lock the agent for the other. With it, both are refused, and the other client still lists the key and signs with it (`ssh-keygen -Y sign` through the agent). Not tested on a live Qubes system or with destination-constrained keys (`ssh-add -h`).

Written with AI assistance.
