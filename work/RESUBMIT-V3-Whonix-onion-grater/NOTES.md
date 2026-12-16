# RESUBMIT-V3-Whonix-onion-grater: lane notes

Writer model: Claude Opus 5.5 (anthropic/claude-opus-5-5). The writer gate found Fable 5.2 unavailable at 00:41 UTC (family.note), so this lane runs on Opus 5.5.

skills loaded: qubes-code-quality debe010d qubes-description-quality 05feccfa clear-human-communication ce0062ea qubes-submission-council cbac893b 2026-12-16T00:43Z
guide read: Whonix/onion-grater 2026-12-16T00:56Z: no guide exists for this repository (references/repos/ on aws2 has none, and no STYLE-*/repos/onion-grater.md on the lab host). Used instead: the repository's AGENTS.md (tests live in org-ai-assisted/dist-ai and run as onion-grater-tests / onion-grater-tests-e2e, the CI job consumer-dist-ai-tests.yml), README.md ("Please discuss before doing significant development work"), and the file's own idioms (per-session client_streams / is_my_stream / event_cb in usr/lib/onion-grater).

## Code notes (C1.2, C3.1, C3.7), 16 Dec 02:00 UTC, final tree 763c7a60
- Owner: FilteredControlPortProxySession, the per-client session object; it already holds per-client filtering state (client_streams) and drops other clients' stream events in event_cb().
- Existing helpers reused: the response-rewriter chaining in handle() (as for circuit-status), the client_pid test of is_my_stream() for loopback clients, the "dropped restricted ... event" debug line format.
- Siblings: tor-browser-mode stream/circuit filtering lives in the same event_cb(); ADD_ONION/DEL_ONION/HSFETCH replies pass through proxy_line() like every command.
- Places this patch changes: class constant MAX_LOOKUPS, __init__ (two collections), is_my_hs_desc_event() (new), event_cb() (drop), recover_controller() (comment), handle() (recording rewriter).
- Duplication counts: "which client owns an onion / looked it up": 0 places on base, 1 on head (is_my_hs_desc_event); recording from tor's replies: 0 on base, 1 on head; remote/local test: reuses client_pid is not None (no second copy of the handler's remote_connection check).
- Size: 84 added lines, 46 code lines. Reason: the fix needs recording, deciding and dropping; dropping all HS_DESC events for remote clients would be smaller but breaks Bisq 2, Haveno and OnionShare.
- Review findings triage (C3.8): round 1 (plan) 4 blocking: 1 rejected with Tor-source evidence plus tests, 2 partly accepted (DEL_ONION removal, 1000 bound; expiry and clearing rejected), 3 accepted (split by action), 4 accepted (chain the rewriter). Round 2 (patch) 3 blocking: 1 accepted (FAILED by reason, fixed in the owner), 2 accepted (commit wording), 3 accepted (live runs). Shortstat 76 -> 84 insertions, all inside is_my_hs_desc_event() and one comment. Round 3 (shape): ship, no change.
- Commit message WARN: S11 dash_semicolon on the literal option --complain; kept.

