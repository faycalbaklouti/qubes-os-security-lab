# FACTS: Whonix/onion-grater#16, revision by its code author

PR title (commit subject plus tag): `Restrict HS_DESC events to the client's onions and lookups [sec:mid]`
Tree that ships: `763c7a60a4ba1e923e64b416f178d08ffd7ba61d` (one commit on `master` `347c8f0`, `usr/lib/onion-grater` only, 84 added lines). It replaces the PR's two commits.

## Security grounds (the item is `sec`; these go first)

- Attacker: a compromised Whonix-Workstation, for example one running malware. It controls only its own connection to the gateway's Tor control port, which onion-grater filters.
- Boundary: the isolation between workstations that share one Whonix-Gateway (sys-whonix on Qubes-Whonix). One workstation is not supposed to learn which onion services another workstation hosts or visits.
- Precondition: the gateway serves two or more workstations and has one of the opt-in profiles that allow `HS_DESC` enabled: 40_bisq, 40_cwtch, 40_haveno or 40_onionshare. Whonix merges the opt-in profiles into one filter that applies to every workstation. The default profile allows neither `HS_DESC` nor `HSFETCH`.
- Shown: on a real Whonix 18 gateway with two workstations, A received every `HS_DESC` event about B's new onion service and B's lookups: 37 and 38 events in two runs with the Bisq profile and 34 with the OnionShare profile on `master`, 39 and 38 with the image's onion-grater 3:14.4-1. With this commit A received none, and with it reverted the events came back (37 and 39, 34).

## Symptom

A workstation that subscribes to `HS_DESC` sees the onion addresses that the other workstations behind the same gateway publish and look up, including onions they open with Tor Browser or curl over SOCKS.

## Cause

Tor sends every `HS_DESC` event to every control connection that subscribed to `HS_DESC`. onion-grater gives each client its own Tor connection and passes the events through.

## The change

- For remote clients, pass on an upload event (`CREATED`, `UPLOAD`, `UPLOADED`) only to the connection that added that onion service with `ADD_ONION`, and a lookup event (`REQUESTED`, `RECEIVED`, `HS_DESC_CONTENT`) only to a connection whose `HSFETCH` of that address Tor accepted.
- `FAILED` goes by its reason: `UPLOAD_REJECTED` to the owner, the lookup reasons to the connection that looked it up, and `UNEXPECTED`, which Tor uses for both, to both. Any other action reaches no remote client.
- The session records the `ServiceID` from Tor's `ADD_ONION` reply before the rule's own response rewriting runs (40_onionshare still redacts the private key), removes it after a successful `DEL_ONION`, and keeps the last 1000 lookups.
- Loopback clients and `--complain` behave as before.

## Why this design

- The state lives in the session object, next to `client_streams`, which tor-browser-mode already uses to drop other clients' stream events in `event_cb()`. No module-level table, no lock, no new option or profile key. It is marked as a Whonix change to keep on resync with Tails, like the file's other Whonix changes.
- The apps need only their own events, each on one control connection: Bisq 2 waits for `UPLOAD`/`UPLOADED` of its own service and for `RECEIVED` or `FAILED` after its own `HSFETCH`, Haveno (netlayer) and OnionShare (stem `await_publication`) for `UPLOAD`/`UPLOADED`, and Cwtch doesn't wait for `HS_DESC`.
- The PR's earlier head also changed regex anchoring, `DEL_ONION` and `GETINFO onions/current` handling, `SETCONF DisableNetwork`, filter matching and `onion-grater-merger`. Those changes are not part of this fix and are left out.

## Limits (behaviour a reviewer should know)

- Tor doesn't say which connection caused a lookup. So a workstation that looked up an address itself also sees later lookups of it by other workstations, for example after `SIGNAL NEWNYM` (allowed by the default profile) clears the descriptor cache. This was reproduced.
- Ownership is per control connection: a second connection from the same workstation doesn't get the first connection's events.
- The session drops an event that reaches `event_cb()` before it has read Tor's reply to the command. Tor sends the events the apps wait for only after a network round trip. The one event Tor writes together with a reply is `REQUESTED`, and no shipped profile passes it.

## Verification (bold Testing and verification fold, three to five sentences; full logs on https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ba1947ff4d4f24f70c10b662f8165ee5fb5c7467/proofs/Whonix__onion-grater__16-r2/README.md)

- Where: Whonix <version> KVM images (CLI, signature checked), one gateway and two workstations, Tor <version>, onion-grater running as the image's systemd service with the profile enabled by `onion-grater-add`. Arms: `master`, this commit, and this commit reverted (`git revert`). The image's onion-grater 3:14.4-1 was run too. Two full runs on the final tree gave the same results.
- Before and after, 40_bisq, runs A and B: on `master` A got 37 and 38 events about B's onion and lookups, with this commit 0 and 0, reverted 37 and 39. 40_onionshare: 34, 0, 34 in both runs. The image's 3:14.4-1 gave 39 and 38 with 40_bisq. The counts vary because Tor uploads to a varying number of HSDirs before B removes its onion.
- Must keep working, checked after the change: B got its own `UPLOADED` (15 or 16 of its 16 uploads before its `DEL_ONION`, with and without the fix), `RECEIVED` and `FAILED`; stem's `create_ephemeral_hidden_service(await_publication=True)`, the call OnionShare makes, finished in about 3 s; `--complain` still passed all 39 events; with the default profile alone `GETINFO version`, `GETINFO status/circuit-established`, `GETINFO net/listeners/socks` and `SIGNAL NEWNYM` answered as before and `SETEVENTS HS_DESC` stayed filtered; browsing worked from both workstations.
- The repository's tests as CI runs them (dist-ai `09c734bc`): `dist-ai-tests-all --core --component onion-grater` passed and `onion-grater-tests-e2e` passed 15/15 on `master` and on this commit. They don't cover event filtering.
- Not tested: Qubes-Whonix with this commit (the leak was shown there before with 3:14.4-1 and 40_bisq, 39 events); the real Bisq 2, Haveno, Cwtch and OnionShare apps (the test clients send their control commands).

## Decisive lines for the trace fold (verbatim, run A; long addresses may be cut after the first characters)

```
# master 347c8f0, profile 40_bisq; B adds an onion, looks up an existing and a never-published onion
B: ADD_ONION NEW:ED25519-V3 Port=9999,10000 -> 250-ServiceID=yagba4bjpil5hkevwkyvtxs2jk56tnzfajmqg2ns5betzlpobhrlehid
B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad result event: RECEIVED
B: HSFETCH am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid result event: FAILED
A: 37 HS_DESC events received

# this commit, same case
B: own UPLOADED seen: True
B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad result event: RECEIVED
B: HSFETCH am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid result event: FAILED
A: 0 HS_DESC events received

# this commit reverted
A: 37 HS_DESC events received

# profile 40_onionshare, B publishes with stem's await_publication=True
master:    B: await_publication completed after 3.2s    A: 34 HS_DESC events received
commit:    B: await_publication completed after 3.2s    A: 0 HS_DESC events received
reverted:  B: await_publication completed after 3.4s    A: 34 HS_DESC events received
```

## References

- Fixes #15 (an edit of #15, queued with this item, narrows it to this problem).
- The proof page lists the model for each step.

## Not for the text

- Don't add Whonix's pull request template checklist (its "Legal agreements accepted" box is the account owner's decision; flagged separately).
- The disclosure sentence is added after the prose round, not by the writer.
