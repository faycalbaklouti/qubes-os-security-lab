# Hostile review of the onion-grater HS_DESC fix (lane D)

## Verdict: FAIL, with a small corrected diff

The fix does what its tests check, and it breaks none of the four apps. But a workstation can still subscribe itself to another workstation's onion address by naming it in an `HSFETCH`, and that brings back two of the three leaks the commit says it closes. Both were reproduced on a real Tor. A third problem is new: every `HSFETCH` argument is kept forever.

Reviewed: commit `4f150f02` on PR #16 head `9a658c5451b427b0a36df3d32ab00c1e8737c950` (upstream master `347c8f0a`). Nothing was posted or pushed. The lane directory was mounted read-only; all work is on copies in this directory.

Corrected diff: `corrected-hsdesc-fix.diff` (replaces the lane's commit, applies on PR #16 head, +54 lines) and `incremental-on-4f150f02.diff` (the same change on top of the lane's commit).

## The three defects

| # | What still goes wrong with `4f150f02` | Evidence |
|---|---|---|
| 1 | Qube A sends `HSFETCH <address of qube B's service>`. From then on A gets every `UPLOAD` and `UPLOADED` event for that address, which only the gateway that hosts the service emits. A learns that another qube on its gateway hosts that address. With the Bisq profile the events carry the HSDir fingerprint, descriptor ID and `HSDIR_INDEX`. | Live Tor: 32 events reached qube A (`logs/live-fix.log`, check S3). Mock: probe P1c. |
| 2 | The address is recorded before the command is sent and never removed, also when Tor refuses the command (`513` for a `.onion` suffix, `552` for an unknown `SERVER=`). So A can watch any address without Tor ever looking it up: when another qube opens that onion over SOCKS, A gets the `RECEIVED` event. | Live Tor: check S4, A saw `HS_DESC RECEIVED duckduckgogg42…` caused by another client's SOCKS connection. Mock: probes P2, P3b. |
| 3 | The fetched set has no limit and takes any argument the profile regex `\S+` allows, up to the 10 kB line limit. 3000 junk `HSFETCH` lines from one connection (Tor answers `513` to each) took about a second and left 30 MB in the set for good. | Mock: probes P11 and P12 (`logs/probes-fix-4f150f02.log`). Not run on a gateway. |

Defect 1 matters for the apps these profiles serve. Bisq, Haveno and Cwtch peers know each other's onion addresses, and Bisq 2's online check sends `HSFETCH` for a peer's address. A user who runs two identities in two workstations on one gateway is the case the fix is meant to protect, and one `HSFETCH` per known peer address links them.

Defect 2 lets a compromised workstation test a list of onion addresses (for example public SecureDrop addresses) against what the other workstations visit, at no cost and with no lookups of its own.

Before the fix all of this leaked without any effort, so the lane's commit is an improvement and not a regression. It just doesn't deliver what the commit message says.

## The correction

`corrected-hsdesc-fix.diff` keeps the lane's design (per source address, ownership from PR #16) and changes three things:

1. An address a qube asked for with `HSFETCH` only unlocks lookup events (`REQUESTED`, `RECEIVED`, `FAILED`, `HS_DESC_CONTENT`). `CREATED`, `UPLOAD` and `UPLOADED` go only to the qube that added the service.
2. The lookup is still recorded before the command is sent, but removed again if Tor's reply isn't `250`. The bookkeeping moves into `proxy_line`, next to PR #16's `ADD_ONION` and `DEL_ONION` bookkeeping, because that is where the reply is.
3. Only the last 1000 lookups per client are kept (`collections.deque(maxlen=1000)`).

It also drops the `.removesuffix(".onion")` on the `HSFETCH` argument (Tor rejects that form, so it only served defect 2) and makes the debug line match the existing "dropped restricted … event" lines.

| Run | `4f150f02` | corrected |
|---|---|---|
| Lane harness `tests/test_hsdesc_isolation.py` | 28/28 | 28/28 |
| Live Tor, leak checks S1 to S4 | S3 and S4 fail | all pass |
| Review probes (mock Tor) | 15/26 | 22/26 |
| `onion-grater-tests` (dist-ai `09c734bc`) | 96/96, lint OK | 96/96, lint OK |
| `onion-grater-tests-e2e` | 15/15 | 15/15 |

The four probes that still fail on the corrected diff are known limits, not regressions:

- P3: after a real, accepted `HSFETCH` of X, the qube keeps seeing lookup events for X that another qube causes, while X is among its last 1000 lookups. Tor's shared descriptor cache limits this, because another qube's visit only triggers a lookup on a cache miss. I found no small way to close it. A per-connection variant that forgets the address at the first result is in `considered-not-recommended/`. It closes more, but it drops `HS_DESC_CONTENT` for the client's own lookups (which works today, see S5) and fails the lane's two-connection check.
- P13: Tor reports a rejected descriptor upload with the same `FAILED` line format as a failed lookup (`dirclient.c`, `hs_control_desc_event_failed` for both), so a qube that fetched X would see a rejected upload of X. Uploads are rarely rejected and the attacker can't cause it.
- P8: PR #16 records ownership only after the `ADD_ONION` reply is read, so an event Tor sends in the same instant is dropped for the owner. In the mock with 0 ms delay `CREATED` was lost 40 of 40 times. On real Tor `UPLOAD` and `UPLOADED` come seconds later (2.7 to 5.6 s in the live runs) and none of the apps wait for `CREATED`, so this is harmless. The shipped Bisq, Haveno and Cwtch patterns don't match Tor's v3 `CREATED` line anyway.
- P9x: an `HS_DESC` event cut short before the HSDir field raises `TypeError` inside stem 1.8.2 and ends stem's event thread. Tor doesn't send such events. It happens before onion-grater's callback and is the same on PR #16 head.

## What held up

- The base leak is real on a real Tor, not only in the mock. On PR #16 head, qube A received qube B's `UPLOAD`/`UPLOADED` events and B's `HSFETCH` result (`logs/live-pr16.log`, S1 and S2 fail). With the lane's fix A received nothing in those two cases.
- "Default sys-whonix is not affected" is right. `30_whonix-default.yml` (anon-gw-anonymizer-config `d85b013`) allows neither the `HS_DESC` event nor `HSFETCH`. With only that profile the real code answers `510 Command filtered` to both (probe P0). One detail worth saying in the PR text: the opt-in profiles are merged into one wildcard filter, so once any of the four is added, every workstation on that gateway can subscribe.
- No other channel in the shipped profiles carries another qube's onion address to a remote client. `CIRC` and `STREAM` are suppressed in every profile a remote client can match (`40_wahay.yml` allows `STREAM` but has no `hosts:` key, so it never matches a remote client). No profile allows `GETINFO` `hs/client/desc/id/…`, `hs/service/desc/id/…` or `onions/detached`. `onions/current` is filtered per owner by PR #16.
- Client flows match the sources the lane cited. Bisq 2 (`bisq-network/tor` `bf20e2a0`) waits for `UPLOAD`/`UPLOADED` of its own address and for `RECEIVED`/`FAILED` after its own `HSFETCH`, all on one control connection. netlayer (`bedaba08`) waits for `UPLOADED`. stem waits for `UPLOAD` then `UPLOADED`. Cwtch's `bine` uses `NoWait`. None reads `CREATED` or events for lookups it didn't start.
- Ordering. In tor <version> `handle_control_hsfetch` sends `250 OK` and then starts the fetch, and a refused command (`513`, `552`) returns before any fetch. Live, the reply always came first. The first event that reaches the client is `RECEIVED` about 1.5 s later, because the shipped `REQUESTED` patterns don't match Tor's v3 line with `HSDIR_INDEX=`.
- Address forms: upper case in `HSFETCH` works (P5), `SERVER=` works (P6), `UNKNOWN` no longer matches anything in the corrected diff (P4), `v2-…` and `.onion` forms are rejected by Tor.
- Reconnects (P7), two qubes fetching the same onion (P14), repeated lookups (P15), a second connection of the same qube (P16, lane check), `--complain` (lane check, P17) and a loopback client (P18) all behave as the commit says.
- `HS_DESC_CONTENT` filtering, which the lane left untested, works in both versions (P10, and live S5 with a real v3 descriptor).
- The lane's harness does drive the real code: real socket server, profile loading, session, stem controller. Only Tor is a mock. Its leak checks fail on PR #16 head and its own-flow checks pass there, so it isn't a test that passes anyway.

## Nits (apply to either version)

- The project suite doesn't touch event filtering. `onion-grater-tests` only checks command patterns, so "96/96 on master, PR #16 and the fix" shows no regression in profile matching and nothing about this change. The summary should say so.
- Commit message: after the correction it must describe the split (hosting events only for the owner, lookup events for the asker), say that a refused lookup isn't kept, and name the remaining limit (P3) in one sentence. `FAILED` only gets through the Bisq profile, and `CREATED` only through the OnionShare profile. Facts for the prose lane are in `commit-msg-notes.txt`; it is not final wording.
- The lane's `SUMMARY.md` "Trade-offs" mentions later fetches by other qubes but not the hosting events and not that a refused `HSFETCH` is recorded.
- `4f150f02` is unsigned; PR #16's first commit is signed. The lane already notes this.
- Events for onion services defined in the gateway's `torrc` (not added over the control port) now reach no remote client. I know of no client that needs them.
- Inherited from PR #16, not from this commit: identity is the source IP, so a new qube that gets a deleted qube's IP inherits its table until onion-grater restarts, and the table is lost when onion-grater restarts while Tor keeps running. Not tested here.

## Evidence tiers

| Tier | What | Where |
|---|---|---|
| Live Tor | tor <version> on the public network, the real `usr/lib/onion-grater` as its own process, shipped `40_bisq.yml`, two control clients told apart by source address on loopback, in a container. Not a Whonix gateway, no real apps. One run per tree. | `probes/live_tor_test.py`, `logs/live-{pr16,fix,corrected}.{log,json,timeline.txt}` |
| Harness | Real onion-grater code against the lane's mock Tor, extended to refuse bad `HSFETCH` arguments like Tor does. | `probes/review_probes.py`, `logs/probes-*.log`, `logs/lane-harness-corrected.log`, `logs/rerun-lane-harness-fix.log` |
| Source | tor <version> tarball from dist.torproject.org (sha256 `1911f5b2…63f3`): `control_cmd.c`, `control_events.c`, `hs_client.c`, `hs_common.c`, `dirclient.c`. Client sources from the lane's `src/`. | `torsrc/` |

The live test created one throwaway onion service per run and fetched two public descriptors (torproject.org and DuckDuckGo onions). Its private key is redacted in the timelines.

## Re-run

In this directory on AWS (`L` = the lane directory `../D-onion-grater-hsdesc`):

```
podman run --rm --cap-add NET_ADMIN -v $L:/lane:ro -v $PWD:/rev:Z localhost/whonix-frontier-test:trixie \
  python3 /rev/probes/review_probes.py --lane-test /lane/tests/test_hsdesc_isolation.py \
  --og /rev/og-fix-4f150f02/usr/lib/onion-grater \
  --profiles /rev/og-fix-4f150f02/usr/share/doc/onion-grater-merger/examples \
  --default-profile /rev/probes/30_whonix-default.yml --label fix

podman run --rm --cap-add NET_ADMIN -v $PWD:/rev:Z localhost/whonix-frontier-test:trixie \
  python3 /rev/probes/live_tor_test.py --og /rev/og-fix-4f150f02/usr/lib/onion-grater \
  --profiles /rev/og-fix-4f150f02/usr/share/doc/onion-grater-merger/examples \
  --label fix --out /rev/logs/live-fix
```

Use `og-corrected` or `og-pr16` instead of `og-fix-4f150f02` for the other trees. The live test needs outbound network and takes about one minute.

## Not done

- No run in a real `sys-whonix`, and no real Bisq, Haveno, OnionShare or Cwtch client.
- The live test ran once per tree. The final mock probes ran twice on `4f150f02` and on the corrected tree with the same results (`logs/probes-*.run2.log`), except the count of lost `UPLOADED` events in the artificial P8 race (0 to 2 of 40). They ran once on PR #16 head.
- The memory growth (defect 3) was measured in the harness process, not on a gateway.
- I didn't check Cwtch beyond the versions the lane used.
