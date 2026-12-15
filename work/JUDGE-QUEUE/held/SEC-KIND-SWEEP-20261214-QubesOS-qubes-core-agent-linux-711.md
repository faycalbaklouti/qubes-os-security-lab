# SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-agent-linux-711: held

- Reason (2026-12-14T16:01Z, orchestrator): Waits for the cross-family check SEC-KIND-XFAM (Opus). The orchestrator releases each retitle that check confirms; never apply one before that.
- 2026-12-14T17:57Z SEC-KIND-XFAM verdict (Claude Opus 5.5, cross-family check of the sweep; R/SEC-KIND-XFAM/VERDICTS.md): needs evidence (stays [bug:mid]). The stale port-53 flows are shown live, but the only party that benefits is a client that can already reach the old resolver directly. No firewall rule or VPN boundary was bypassed. #11321/#704, which the sweep calls an exact parallel, concern dom0 firewall rules, not DNS servers. Missing: a VPN or ProxyVM run where the stale (offloaded) flow sends a client's DNS outside the tunnel after the VPN comes up, or a qube whose firewall forbids the old resolver yet reaches it. Do not apply this sweep item; nothing public changed (judge JQ-SECKIND-CLOSE).


Resolved 2026-12-15 (orchestrator): SEC-KIND-XFAM finished; SEC-KIND-XFAM verdict: needs evidence, stays bug until it exists. Nothing left to do for this item.
