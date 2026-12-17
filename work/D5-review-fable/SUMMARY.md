# Lane D5: hostile review of the third onion-grater HS_DESC fix (`corrected-d3.diff`)

## Verdict: PASS_WITH_NITS

`corrected-d3.diff` (on PR #16 head `9a658c5451b4`, sha256 `f5013bd2…398d`, result file sha256 `170b5a71…fd05`) leaks nothing new, has no deadlock, and keeps its tables right on every error path I could drive. Two things need changing before it goes onto the PR, and one is the orchestrator's call:

1. **One code edit (advised):** cut the hold from 5 s to 1 s. The hold can stall the client's own connection for up to twice its length when Tor is slow or closes the connection. `nit-hold-timeout.diff`, tested.
2. **Text (required):** the "remaining limit" paragraph in the commit message and PR body understates what is left. On live Tor, a workstation that looked an address up once and then sent `SIGNAL NEWNYM` saw another workstation's visit of that onion. Every version of this fix has that limit; the code can't close it, the text has to say it.
3. **Your call:** a version without the hold exists (`simple-alternative.diff`, +52/-0 against +100/-8). It gives the same results on every leak check, has none of the stalls, and sometimes drops the client's own `REQUESTED` event in the mock. No shipped profile forwards that event. Details below.

Nothing was posted or pushed. Other lanes' directories were only read.

## What I checked, and the result

Evidence tiers: "live" is tor <version> on the public network in a container with the real onion-grater as its own process; it is not a Whonix gateway and no real app ran. "Mock" is the real onion-grater code against the lane's mock Tor. The AWS host was heavily loaded throughout (load average 70 to 167 on 16 vCPUs), which matters for every timing number here.

| Question | Result for `corrected-d3.diff` | Tier, log |
|---|---|---|
| Can Tor's first `HS_DESC` event reach the proxy before the `250`? | On Tor's own control port the `REQUESTED` event came in the same read as the `250`, after it, in 90 of 90 lookups (three runs of 30). Never before it. Source agrees: `handle_control_hsfetch` sends `250` and then starts the fetch. Two threads in stem pick the two lines up, so the event thread can still run first. | live, `logs/live-order-*.log` |
| Does the hold fix that, or drop events? | It fixes it. The client's own `REQUESTED` arrived in 60 of 60 live lookups (one connection and listener on a second connection) and 360 of 360 in the mock, including when the mock sends the event 50 ms before the reply. | live + mock, `logs/live-order-d3.log`, `logs/d5-probes-d3.log`, `logs/d5-slow-d3.r*.log` |
| Refused `HSFETCH` (the two defects lane D3 found in `2d7decca`) | Both reproducers fail on `2d7decca` and pass on the fix. My own probe M2 agrees: an event for the address during a refused round trip is not passed on. | live + mock, `logs/rerun-verify-defects.log`, M2 |
| Retry after `SocketClosed` | One entry, own result delivered (M6). | mock |
| Exception inside `msg()` (malformed reply) | Nothing kept, no in-flight entry left behind (M7). `2d7decca` keeps the address here, a third bookkeeping defect of that version. | mock |
| Can one client delay another? | No. While qube A had a command in flight for 7 s, qube B got `UPLOADED` after 0.3 s and its lookup result after 0.2 s (M4). The hold is keyed by client and only that client's event thread waits. | mock |
| Deadlock, lock order | None. Every wait is bounded by the timeout. But see the stalls below. | mock + reading stem 1.8.2 |
| Memory while held | Bounded by how long Tor takes to answer. Held events wait in stem's unbounded queue, but only while a command of the same client is in flight, and an in-flight entry is always removed (`finally`). 3001 pipelined lookups took the same time on all trees (87 to 103 s on this loaded host), so the hold costs no throughput. | mock, M10 |
| `--complain` | Events pass unfiltered and without delay, also during a slow command (M8). | mock |
| Local client, second connection of one qube, malformed events | As before (lane harness 28/28, probes P9, P16, P17, P18). | mock |
| Live checks S1 to S4 on this tree | All pass. Lane D3 had not run them on its fixed tree. | live, `logs/live-d3.log` |
| Lane harness, `onion-grater-tests`, e2e | 28/28, pass with lint OK, 15/15. | `logs/rerun-*.log` |
| Review probes | 20 or 21 of 26 in my four runs (lane D3 reported 22). See "Probe flakes". | mock |

## Nit 1: the 5 s hold can stall the client's own connection

While an event is held, stem's event thread keeps stem's listener lock, and stem's `msg()` joins the event thread when the socket closes. So the hold shows up in three places. All need a Tor that is slow to answer or closes the connection, and all hit only the qube whose command is in flight.

| Case (mock Tor) | `corrected-d3.diff` (5 s) | with `nit-hold-timeout.diff` (1 s) | no hold |
|---|---|---|---|
| M5: Tor closes the connection mid-command, 3 events about other qubes' onions queued. Time until the retried command is answered. | 10.0 to 10.2 s | 2.0 s | 0.06 to 0.13 s |
| M9: Tor takes 7 s to answer; `SETEVENTS` on another connection of the same qube whose event thread holds a foreign event. | 5.8 to 5.9 s | 0.7 to 1.7 s | under 10 ms |
| M3: same slow answer; the qube's own `UPLOADED` queued behind a foreign event. | 6.8 s | 1.8 s | under 10 ms |

Three runs each, `logs/d5-slow-*.r[123].log`. The M10 line in those logs is marked skipped.

Exact edit (`nit-hold-timeout.diff`, on top of `corrected-d3.diff`):

```diff
-                timeout=5.0,
+                timeout=1.0,
```

With it, both D3 reproducers still pass (`logs/verify-d3nit.log`), the own `REQUESTED` arrived 60 of 60 live and 360 of 360 in the mock. The price: if Tor takes more than 1 s to answer, an event that arrived before the answer is dropped. With 5 s that already happens at 7 s (M3, second line). Real Tor answers both commands within the same main-loop run.

## Nit 2: the text must state the remaining limit plainly

Known since the first review as "P3": after an accepted `HSFETCH` of X, a qube sees lookup events for X that other qubes cause. My first review said Tor's shared descriptor cache limits this. That is only half true, and I correct it here.

Live, with the profile the real `onion-grater-merger` makes of the default Whonix profile plus `40_bisq.yml` (`logs/live-watch2-d3.log`, `.timeline.txt`):

| Qube A does | Another qube then opens the onion over SOCKS | Qube A sees |
|---|---|---|
| W2: `HSFETCH X` | visit succeeds from the cache | nothing |
| W1: `HSFETCH X SERVER=<random relay>` | Tor got `NOT_FOUND`, retried at another directory by itself and cached the result | nothing |
| W3: `HSFETCH X`, then `SIGNAL NEWNYM` | cache was emptied, Tor fetches again | `650 HS_DESC RECEIVED X` 4.3 s after the visit started |
| W4: `HSFETCH X` for an address whose descriptor isn't found | nothing to cache | the `FAILED` events of the visit |

`SIGNAL NEWNYM` is allowed to every workstation by `30_whonix-default.yml` and empties Tor's client descriptor cache (`hs_client_purge_state`). So a compromised workstation can check on purpose whether other workstations on the gateway visit up to 1000 addresses it chose: one accepted `HSFETCH` each, then `NEWNYM` now and then. It sees `RECEIVED`/`FAILED` with the address and the time, nothing about hosting. This is the same for `2d7decca`, `corrected-d3.diff` and the no-hold variant, and far less than before the fix (every event to every subscriber, no effort). Filtering by address can't close it, because Tor doesn't say which client caused a lookup. I don't recommend a time limit on the table: the qube can just repeat the `HSFETCH`.

Facts for the prose lane (not final wording):

- Commit message, paragraph 3: an `HSFETCH` target is recorded only after Tor replies `250`; while a client has an `ADD_ONION` or `HSFETCH` in flight, `HS_DESC` events that aren't known to be that client's wait for Tor's reply, for at most 1 s (5 s if nit 1 isn't taken).
- "Remaining limit" paragraph, commit message and PR body: say that a workstation can use it on purpose, for up to 1000 addresses, and that Tor's cache doesn't prevent it because `SIGNAL NEWNYM` (default profile) empties the cache. Tested live once.
- Lane D3's `SUMMARY.md`: the diff is +100/-8, not +99/-7. "`UPLOADED` missed 0/40 in P8" didn't hold on the loaded host (0 to 8 of 40, see below).
- Still open from lane D3 and now a standing rule: no run on a real Whonix gateway yet, so the PR update stays a draft or waits for that run, and the PR body needs the full traces in `<details>` blocks.

## The simpler alternative

`simple-alternative.diff` (+52/-0 on PR #16 head, tree `og-simple/`): record the `HSFETCH` target after the `250`, next to the existing `ADD_ONION`/`DEL_ONION` bookkeeping, and filter events. No condition variable, no in-flight table, no change to the `try`/`except` in `proxy_line`.

| | `corrected-d3.diff` | `simple-alternative.diff` |
|---|---|---|
| Size | +100/-8 | +52/-0 |
| D3 reproducers, M2, M6, M7 (leaks, retry, exception) | pass | pass (`logs/verify-simple.log`) |
| Stalls M3, M5, M9 | 5.8 to 10.2 s | none |
| Own `REQUESTED`, live Tor | 60/60 | 60/60 (one run) |
| Own `REQUESTED`, mock, event right after the reply, same connection | 0 of 120 lost | 3 of 120 lost |
| Same, listener on a second connection of the qube | 0 of 120 lost | 33 of 120 lost |
| Same, event 50 ms before the reply (Tor doesn't do this) | 0 of 120 lost | 120 of 120 lost |
| Own `RECEIVED`/`FAILED`, own `UPLOAD`/`UPLOADED` | never lost | never lost |
| Review probes, same host load | 21/26 | 21/26 |

What the hold buys is the client's own `REQUESTED` event, and an `ADD_ONION` event sent in the same instant as the reply. No shipped profile forwards Tor's v3 `REQUESTED` line: the patterns in `40_bisq.yml`, `40_cwtch.yml` and `40_haveno.yml` expect two fields after `NO_AUTH`, Tor sends three, and the catch-all rule blanks the line. None of the apps waits for it. Real Tor builds and uploads descriptors seconds after the `ADD_ONION` reply.

My view: `corrected-d3.diff` with the 1 s edit is fine to submit, and the more careful of the two. If the maintainer objects to the size or the condition variable, `simple-alternative.diff` is the fallback and loses nothing a shipped profile delivers. It hasn't had its own hostile review.

## Probe flakes on the loaded host

The first-review probes use fixed waits (0.25 s, 0.8 s, 120 s), and the host was overloaded, so some fail by timing:

- P12 (5002 pipelined lookups, newest result within 120 s) failed on all three trees in the same-load comparison (`logs/cmp-probes-*.log`, 21/26 each, same five failures). It isn't caused by the hold.
- P8 `UPLOADED` missed 0, 2, 8 of 40 on `corrected-d3.diff`, 1 and 1 on `2d7decca`, 1 and 3 on the simple variant. The probe looks 0.25 s after the command.
- P14 failed once on `corrected-d3.diff` (`logs/rerun-probes.log`) and passed in the two comparison runs on all trees.

I can't show from these runs that none of this is the patch, only that the other trees fail the same way under the same load. A rerun on a quiet host would settle it.

## Not done, and one mistake

- No run in a real `sys-whonix` and no real Bisq, Haveno, OnionShare or Cwtch.
- The `NEWNYM` check (W3) ran once. An earlier try of W3 used an address whose descriptor wasn't found, so it tested W4 instead; kept as `logs/live-watch2-d3.first-try.*`.
- I expected `HSFETCH X SERVER=<any relay>` to avoid the cache. It doesn't (W1): Tor retries at another directory.
- The live ordering runs through onion-grater ran once per tree.
- I deleted this lane directory by mistake partway through (a cleanup command with an empty variable). Only this directory was affected. All trees, scripts and runs were redone; every log here is from after that.
- The M3 lines in `logs/d5-probes-*.log` are not reliable: on the loaded host that probe sent its events before the command was in flight (8 ms for `corrected-d3.diff`). The probe was fixed to wait for the command; use `logs/d5-slow-*.r[123].log` for M3.

## Files (`/srv/qubes-lab/runs/completion-20261212/D5-review-fable/`)

- `nit-hold-timeout.diff` (on top of `corrected-d3.diff`), tree `og-d3-nit/`
- `simple-alternative.diff` (on PR #16 head), tree `og-simple/`
- `og-d3-full/` copy of lane D3's `og-fixed/`, `og-pr16/` the PR head file
- `probes/d5_probes.py` (mock, M1 to M10), `probes/live_order.py`, `probes/live_watch.py`
- `scripts/setup.sh`, `run-all.sh`, `run-batch3.sh`, `run-probes-compare.sh`, `run-live-watch2.sh`, `mk_simple.py`
- `logs/` raw output, `logs/sha256.txt`, `results.json`

Re-run: `bash scripts/setup.sh` once, then `bash scripts/run-all.sh`, `bash scripts/run-probes-compare.sh`, `bash scripts/run-batch3.sh` (about 50 minutes on the loaded host; the live parts need outbound network).
