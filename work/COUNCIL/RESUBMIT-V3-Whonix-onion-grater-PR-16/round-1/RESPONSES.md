# Round 1 (plan): responses by the author (Claude Opus 5.5)

Critic: openai/gpt-6.3-astra. Choice: C, revised. Every point answered below; PLAN.md is revised with the changes marked "accepted".

## BLOCKING

1. Ordering: an owner's event could reach `event_cb()` before the session records the address. Rejected as stated, with evidence, and covered by a test.
   Evidence from tor <version>: `RECEIVED`, `FAILED` and the content event of a lookup are sent only from the HSDir response handlers (`hs_client.c` `client_dir_fetch_200/400/404/unexpected`), that is after a round trip over a Tor circuit. `CREATED`, `UPLOAD` and `UPLOADED` are sent only from the periodic service event (`mainloop.c:2258` -> `hs_service_run_scheduled_events` -> `run_build_descriptor_event`/`run_upload_descriptor_event`) and from the upload response (`dirclient.c:2825-2842`); `hs_service_add_ephemeral` only registers the service. The one event tor writes together with a reply is `REQUESTED` (`hs_client.c:429`, right after `send_control_done` in `handle_control_hsfetch`), and no shipped profile passes tor's v3 `REQUESTED` line (the patterns don't allow its `HSDIR_INDEX=` field), so no client gets it before or after this change. A failed lookup is never immediate: a refused `HSFETCH` (513/552) produces no event at all.
   Change: the plan names this limit in the commit message (an event tor sends in the same write as the reply can be lost for its owner; with the shipped profiles that is only `REQUESTED`, which none of them passes). Test: the harness case with the owner's `RECEIVED`/`FAILED` sent 0 ms after it reads the reply in the mock, plus the live runs on a real gateway (owner gets every `UPLOAD`, `UPLOADED`, `RECEIVED`, `FAILED`; repeated runs).

2. Lifetime of the state. Partly accepted.
   Accepted: a service ID is removed when tor answers `250` to the client's `DEL_ONION` (the onion's ownership then runs from the `ADD_ONION` reply to the `DEL_ONION` reply or the end of the connection), and the lookups are bounded to the last 1000 of the connection (a class constant next to `MAX_LINESIZE`, `collections.deque(maxlen=...)`), so a Bisq 2 connection that runs for days doesn't grow without limit.
   Rejected: ending a lookup's permission at its first result. Tor sends several results for one lookup (one per HSDir it asks, each `RECEIVED` or `FAILED` followed by a content event), and a client can renew the window with another `HSFETCH` at any time, so expiry adds code and closes nothing; the remaining limit (a client that looked up X sees later lookups of X) is stated in the commit message. Rejected: clearing both collections on controller recovery. When only onion-grater's connection to tor drops, detached onions and pending lookups survive in tor and their events reach the new connection, so clearing would drop the owner's events; services that died with the old connection leave only stale entries that no event matches.

3. The action filter grants more than needed. Accepted.
   An onion service's owner now gets only its upload events (`CREATED`, `UPLOAD`, `UPLOADED`, `FAILED`), and a lookup's events (`REQUESTED`, `RECEIVED`, `FAILED`, content) go only to a client that looked it up. `FAILED` is in both because tor reports a failed upload and a failed lookup the same way (`UPLOAD_REJECTED`/`UNEXPECTED` vs `NOT_FOUND`/`QUERY_REJECTED`/`BAD_DESC`/`UNEXPECTED`); stem's `await_publication` needs the owner's upload `FAILED`. Remaining limits stated: a failed lookup of the client's own service by another client reaches the owner; events with an unknown address reach no remote client. Tests: two clients looking up the same onion; a client looking up another client's service gets its lookup events but no upload events.

4. Keeping the profile's response rewriting. Accepted (it was the design, now written down): the recording wrapper reads tor's raw reply and then calls the rule's own rewriter, as the circuit-status wrapper does; event filtering runs before the profile's event rewriting and suppression, which stay as they are. Test: the 40_onionshare `PrivateKey` redaction in the harness.

## NON-BLOCKING

- Session ownership: accepted; the commit message says a second connection doesn't get the first connection's events, and the harness tests it.
- Remote vs local clients: rejected. The test that marks a local client is `self.client_pid is not None`, the one `is_my_stream()` uses. Reusing the handler's `remote_connection` would need a new attribute or a second copy of that check, and the only clients it adds (Tails' Tor Browser network namespace, `LOCAL_VETH_NETWORK`) don't exist on a Whonix-Gateway. `--complain` keeps passing everything; local clients are checked.
- Scope: accepted (same as the plan).
- Issue closure: accepted; the issue-edit narrows #15 to the HS_DESC problem, keeps its evidence and removes the listing and deletion claims before the PR says `Fixes #15`. No one else has commented on #15.
- Test placement: partly accepted. The CI suites run on `master` and the branch. A new test in `org-ai-assisted/dist-ai` is a second submission to another repository; it is recorded as a follow-up in SUMMARY.md, not added to this PR.
- Maintainer preference: accepted; PLAN.md now cites the Whonix files themselves.
- Prose points on the plan: taken into FACTS.md.
