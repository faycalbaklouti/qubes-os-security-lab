# SEC-KIND-SWEEP-20261214-palainp-qubes-mirage-dnshole-12: held

- Reason (2026-12-14T16:01Z, orchestrator): Waits for the cross-family check SEC-KIND-XFAM (Opus). The orchestrator releases each retitle that check confirms; never apply one before that.
- 2026-12-14T17:57Z SEC-KIND-XFAM verdict (Claude Opus 5.5, cross-family check of the sweep; R/SEC-KIND-XFAM/VERDICTS.md): keep [bug:mid]. dnshole filters only DNS sent to its resolver address and forwards other traffic (in the proof's regression table, HTTP to other hosts works), so a compromised client can bypass the blocklist with any other resolver. The source-port trick adds nothing. The spoofed queries were processed, but no effect on another client was shown. The maintainer called point 2 "unlucky (or intended)". Do not apply this sweep item; nothing public changed (judge JQ-SECKIND-CLOSE).


Resolved 2026-12-15 (orchestrator): SEC-KIND-XFAM finished; SEC-KIND-XFAM verdict: stay bug, no retitle. Nothing left to do for this item.
