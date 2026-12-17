# Lane D: onion-grater cross-workstation HS_DESC observation

## Verdict

The leak is real at harness tier. On current upstream `master` (`347c8f0a`) and on PR #16's head (`9a658c54`), a workstation that has the merged `40_bisq`, `40_cwtch`, `40_haveno` or `40_onionshare` profile and subscribes to `HS_DESC` receives the onion addresses that another workstation on the same gateway looks up or hosts. The patch in this lane stops that and keeps the events each app needs. Default `sys-whonix` is not affected, because no default profile allows `HS_DESC`.

Evidence tier: harness. The test runs the real `onion-grater` code (socket server, profile loading, session handling, stem 1.8.2 controller) against a mock Tor control port. Two clients connect from 10.137.0.11 and 10.137.0.12, the way Qubes-Whonix workstations do. The mock uses the `HS_DESC` format strings found in the tor <version> binary, and like Tor it sends every `HS_DESC` event to every subscribed connection. This was not run against a live Tor network or in a live `sys-whonix`. An offline real Tor emits no `HS_DESC` events, so it can't stand in for one.

| What qube A (attacker) sees | master | PR #16 | PR #16 + fix |
|---|---|---|---|
| `RECEIVED`/`FAILED` for qube B's `HSFETCH` target (bisq, cwtch, haveno) | yes | yes | no |
| `CREATED`/`UPLOAD`/`UPLOADED` for qube B's own onion (all 4 profiles) | yes | yes | no |
| `RECEIVED` for an onion that qube B visits over SOCKS (bisq, cwtch, haveno) | yes | yes | no |
| Harness result | 12/28 | 12/28 | 28/28 |

The 40_bisq profile also forwards the `UPLOAD` HSDir, descriptor ID and `HSDIR_INDEX` fields verbatim to other qubes. After the fix those reach only the owner.

## Why the earlier filter broke clients

The v1 filter (`sub-p6b.../kicksecure-onion-grater-isolation-and-merger.diff`) dropped every `HS_DESC` event whose address wasn't in the `ADD_ONION` ownership set. It didn't track `HSFETCH`, so Bisq 2 never got the `RECEIVED`/`FAILED` answer to its own peer lookups. The v2 review concluded this from reading the code (`REPORT.md` §"HS_DESC is not fixed in v2"); it wasn't observed with a real client. In this lane, a mutant of the fix with `HSFETCH` tracking removed reproduces exactly that break: 5 of 28 checks fail, all of them own-`HSFETCH` results (`run-no-hsfetch.out`).

What each client needs (from source):

| Client | Source checked | Needs |
|---|---|---|
| Bisq 2 | `bisq-network/tor` `bf20e2a0` (submodule of bisq2 `59a6312d`): `PublishOnionAddressService`, `OnionServiceOnlineStateService` | `UPLOADED` (or the old shortened `UPLOAD`) for its own `ADD_ONION` ServiceID; `RECEIVED` or `FAILED` (with `REASON=`) for its own `HSFETCH <id>` |
| Haveno | haveno `84202bd4` uses `haveno-dex/netlayer` `bedaba08`: `TorEventHandler.hiddenServiceEvent` | `UPLOADED` for its own service. Haveno never calls netlayer's `isHiddenServiceAvailable`/`HSFETCH` (grep of a full checkout) |
| OnionShare | `onionshare/onionshare` `064bb64b`: desktop calls `create_ephemeral_hidden_service(await_publication=True)` (stem) | `UPLOAD`/`UPLOADED` for its own ServiceID (stem's wait loop matches `event.address == service_id`) |
| Cwtch | `openprivacy/connectivity` v1.11.1 + `openprivacy/bine` v0.0.5 (Go module proxy zips) | Nothing: `Listen` uses `NoWait: true`, so it doesn't wait for `HS_DESC`; there's no `HSFETCH` call |

None of the four uses `HS_DESC` events for lookups that Tor starts on its own for a SOCKS connection.

## The fix

The fix is `hsdesc-fix.diff`: one commit, +34 lines, `usr/lib/onion-grater` only. It applies on PR #16's head `9a658c5451b427b0a36df3d32ab00c1e8737c950` (branch `fix/hsdesc-own-onions`, commit `4f150f02`). It does not apply to `master`, because it uses PR #16's per-qube `owner_key` and ownership table.

- For remote clients (`owner_key` = `host:<source IP>`, the same scope PR #16 uses for `DEL_ONION` and `onions/current`), `event_cb` drops an `HS_DESC` or `HS_DESC_CONTENT` event unless its address is in that qube's `ADD_ONION` set or in a new `CLIENT_FETCHED_ONIONS` set.
- An allowed `HSFETCH <addr>` adds `addr` to that qube's fetched set before the command goes to Tor, because Tor emits `REQUESTED` right after the `250 OK`. Fetched addresses are kept apart from owned ones, so `HSFETCH` never grants `DEL_ONION` rights.
- Local (loopback) clients and `--complain` are unchanged. No profile YAML changes and no new option are needed. It follows PR #16's always-on per-qube ownership instead of the old per-profile `own-onions-only` switch.

## Tests

- `tests/test_hsdesc_isolation.py`: 28 checks. Leak checks for all four profiles, plus own-flow regression checks: own `UPLOADED`; own `RECEIVED` after `HSFETCH`; Bisq's own `FAILED REASON=NOT_FOUND`; a second connection from the same qube sees that qube's events; real stem `create_ephemeral_hidden_service(await_publication=True)` through the OnionShare profile completes; `--complain` still disables filtering.
- `pre-fix.log`: master 12/28, PR #16 12/28. All 16 failures are leak checks, and every own-flow check passes.
- `post-fix.log`: fix 28/28. The no-HSFETCH mutant gets 23/28. The project's own suite (`org-ai-assisted/dist-ai` `09c734bc`, `onion-grater-tests` with `ONION_GRATER_REPO`) gives `96/96 checks passed` plus the W^X lint OK on master, on PR #16 and on the fix.
- How to re-run (in the lane dir): `podman run --rm --cap-add NET_ADMIN -v $PWD:/lane:Z localhost/whonix-frontier-test:trixie python3 /lane/tests/test_hsdesc_isolation.py --og /lane/trees/<t>/usr/lib/onion-grater --profiles /lane/trees/<t>/usr/share/doc/onion-grater-merger/examples`

## Trade-offs and residual

- A qube keeps seeing events for an address it once fetched, until the gateway restarts. A compromised qube could `HSFETCH` a guessed onion and then notice later fetches of that onion by other qubes. Tor's shared client descriptor cache limits this, because after the attacker's own fetch another qube's visit usually needs no fetch. Clearing the entry on the first result would close this further, but it adds per-connection race handling. I left it out to keep the diff small.
- The fetched set isn't bounded. A malicious qube can grow it with many `HSFETCH` calls. That is the same class as the already-reported missing connection limit (OG-04).
- Two qubes behind the same source IP would share ownership. That doesn't happen in Qubes-Whonix.

## Recommended upstream route

Add it as a second commit on PR #16. The PR is open, has 0 comments and no review, and was opened by the same account on 2026-12-11. Issue #15 already lists this as item 4, so the commit completes "Fixes #15". The PR body sentence "`HS_DESC` filtering left out as noted in #15" then needs one edit. The commit must be signed like the first one. The draft message is in `commit-msg.txt`. If the maintainer prefers small PRs, the same diff works as a follow-up PR stacked on #16, but it can't merge before #16.

## Not confirmed

- No live test (real Tor network, real `sys-whonix`, real Bisq/Haveno/OnionShare/Cwtch clients). The client needs come from reading their source at the commits above.
- Cwtch's current release may use a newer `connectivity` than v1.11.1. I couldn't clone git.openprivacy.ca (HTTP 403) and used the Go module proxy copy instead.
- `HS_DESC_CONTENT` filtering is covered by the same check but not tested, because every shipped profile suppresses it.
- Side observation, out of scope and not tested: Haveno's own Tails profile allows `PoW*=` parameters in `ADD_ONION`, but Whonix's `40_haveno.yml` doesn't. If current Haveno sends them, its `ADD_ONION` would be filtered on Whonix.
