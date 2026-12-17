# Lane D3: final hostile review of `2d7decca156d` for `Whonix/onion-grater#16`

## Verdict: FAIL (two bypasses of the refused-`HSFETCH` check, plus a verified fix and prose nits)

Commit `2d7decca156d` (`D2-onion-grater-final`) passes all existing tests, but putting the `HSFETCH` target into `CLIENT_FETCHED_ONIONS` *before* Tor accepts the command leaves two ways for a remote workstation to subscribe itself to arbitrary onion addresses without Tor ever performing a network lookup:

| # | Defect in `2d7decca156d` | Evidence tier & result |
|---|---|---|
| 1 | **Permanent table poisoning on control-socket retry (`proxy_line` lines 366-397).** `proxy_line` appends `hsfetch.group(1).lower()` before `self.controller.msg(...)`. When `msg()` raises `stem.SocketClosed` or `stem.SocketError`, `proxy_line` reconnects and calls `self.proxy_line(..., retry=True)` *without* removing that speculative entry. The recursive call appends a second copy, and when Tor refuses the command (`552` / `513`), `.remove(...)` deletes only one copy. With `40_haveno.yml` (alone or merged), an attacker triggers this at will: sending `AUTHCHALLENGE SAFECOOKIE bad` (allowed by `40_haveno.yml`) makes real Tor <version> reply `513 Invalid base16 client nonce` and close the session's control socket, so the very next `HSFETCH <target> SERVER=00...00` permanently records `<target>` in `CLIENT_FETCHED_ONIONS` even though Tor rejected it with `552`. Repeating the two lines poisons up to 1,000 watched onion addresses with zero network traffic. | **Live Tor <version>** (container, `40_haveno.yml`): `2d7decca156d` FAIL (`CLIENT_FETCHED_ONIONS=['duckduckgogg42...']` after `552`), `corrected-d3.diff` PASS (`[]`). Log: `logs/verify-defects-and-fix.log`. |
| 2 | **Speculative-insert race window during in-flight refused `HSFETCH` (`40_bisq.yml`, `40_cwtch.yml`, `40_haveno.yml`).** Even without a socket close, `<target>` sits in the shared `CLIENT_FETCHED_ONIONS[self.owner_key]` for the entire localhost round-trip to Tor on every `HSFETCH <target> SERVER=00...00` (`552 Server not found`). Two connections from Qube A looping that refused command keep `<target>` in Qube A's table for most of wall-clock time without triggering any Tor descriptor fetch, leaking another workstation's SOCKS lookup events on a listener connection from Qube A. | **Harness** (real `onion-grater`, `40_bisq.yml`, 2 spammer threads): `2d7decca156d` FAIL (leaked **15/20** Qube B SOCKS visits), `corrected-d3.diff` PASS (**0/20** leaked). Log: `logs/verify-defects-and-fix.log`. |

Nothing was posted or pushed, and `D2-onion-grater-final` was mounted read-only throughout.

## Reproducer

Run inside `localhost/whonix-frontier-test:trixie` (`verify_defects_and_fix.py` runs both defects against `2d7decca156d` and against `og-fixed` in isolated subprocesses):

```bash
podman run --rm --cap-add NET_ADMIN \
  -v /srv/qubes-lab/runs/completion-20261212/D2-onion-grater-final:/d2:ro \
  -v /srv/qubes-lab/runs/completion-20261212/D-onion-grater-hsdesc:/lane:ro \
  -v /srv/qubes-lab/runs/completion-20261212/D3-review-carbon:/out:Z \
  localhost/whonix-frontier-test:trixie python3 /out/verify_defects_and_fix.py
```

## Verified fix (`corrected-d3.diff`)

Instead of inserting the `HSFETCH` argument before Tor replies and trying to delete it on failure, track per-client in-flight sequence IDs (`CLIENT_INFLIGHT_HS`) on a `threading.Condition(OWNED_ONIONS_LOCK)` and insert into `CLIENT_FETCHED_ONIONS` **only after** `response.startswith("250")`:

- When `event_cb` / `is_my_hs_desc_event` sees an unmatched event while that same client has an `ADD_ONION` or `HSFETCH` in flight, it snapshots the current in-flight IDs for `self.owner_key` and waits on `OWNED_ONIONS_COND` (bounded by `timeout=5.0`) until those specific requests finish, then checks `CLIENT_OWNED_ONIONS` and `CLIENT_FETCHED_ONIONS`.
- Refused commands (`513`, `552`) and failed sockets (`stem.SocketClosed`, `stem.SocketError`) never touch `CLIENT_FETCHED_ONIONS`, never evict valid entries from `deque(maxlen=1000)`, and cannot leak across retries.
- Stem's `_reader_loop` and `_event_loop` run on separate threads (`_event_queue` is unbounded) and `self.respond()` runs after `finally:` notifies the condition, so waiting in `event_cb` cannot deadlock `_reader_loop` or `msg()`. Waiting only on the snapshot `wait_ids` prevents starvation if a client pipelines further commands, and keying by `self.owner_key` means one workstation never delays another workstation's events.

Patch files:
- `/srv/qubes-lab/runs/completion-20261212/D3-review-carbon/corrected-d3.diff` (applies cleanly on PR #16 head `9a658c5451b4`, 1 file changed, `+99/-7`)
- `/srv/qubes-lab/runs/completion-20261212/D3-review-carbon/incremental-on-2d7decca156d.diff` (delta on top of `2d7decca156d`)

## Other code checks on `usr/lib/onion-grater`

- **Hosting vs lookup action split:** Sound. `CREATED`, `UPLOAD`, and `UPLOADED` require `event.address in CLIENT_OWNED_ONIONS`; `HSFETCH` only unlocks `HSDescContentEvent` and `REQUESTED` / `RECEIVED` / `FAILED`. Checked against `tor-<version>` (`hs_control.c`, `control_events.c`, `dirclient.c`).
- **Thread safety & locking:** Every read and mutation of `CLIENT_OWNED_ONIONS`, `CLIENT_FETCHED_ONIONS`, and `CLIENT_INFLIGHT_HS` is protected by `OWNED_ONIONS_LOCK` / `OWNED_ONIONS_COND`.
- **Address normalisation:** Sound. Tor's `handle_control_hsfetch` (`control_cmd.c:1466`, `hs_common.c:803`) accepts only 56-character base32 v3 addresses (case-insensitive) and rejects `.onion` suffixes, quotes, `UNKNOWN`, and v2 IDs with `513`. Tor formats all `HS_DESC` / `HS_DESC_CONTENT` addresses in lowercase 56-char base32 (`hs_build_address`), matching `.lower()`.
- **Malformed input & exceptions:** Unknown `HS_DESC` actions, `UNKNOWN` addresses (`None` in `HSDescContentEvent`), and `HSFETCH` with no arguments under `--complain` do not raise exceptions.
- **Memory bounds:** With post-`250` insertion, `CLIENT_FETCHED_ONIONS` stores at most 1,000 Tor-validated 56-byte addresses per client IP (< 120 KB per workstation), and `CLIENT_INFLIGHT_HS` deletes empty sets in `finally:`.
- **Local clients & `--complain`:** Unchanged (`self.owner_key` is `None` when `pid_based_connection` is true on loopback; `GLOBAL_ARGS.disable_filtering` bypasses `event_cb` filtering).

## Test rerun results

| Suite | `2d7decca156d` (D2) | `corrected-d3.diff` (D3) | Logs |
|---|---|---|---|
| `verify_defects_and_fix.py` (Defect 1 live Tor + Defect 2 harness) | **0/2 (FAIL)** | **2/2 (PASS)** | `logs/verify-defects-and-fix.log` |
| Lane harness `test_hsdesc_isolation.py` | 28/28 | 28/28 | `logs/lane-harness.log`, `logs/fixed-lane-harness.log` |
| Review probes `review_probes.py` | 22/26 (limits P3, P8, P9x, P13) | 22/26 (limits P3, P8*, P9x, P13; `UPLOADED` missed 0/40 in P8) | `logs/probes.log`, `logs/fixed-probes.log` |
| `onion-grater-tests` (`dist-ai` `09c734bc`) | 96/96, W^X lint OK | 96/96, W^X lint OK | `logs/dist-ai-tests.log`, `logs/fixed-dist-ai-tests.log` |
| `onion-grater-tests-e2e` (clean container) | 15/15 | 15/15 | `logs/dist-ai-e2e-clean.log`, `logs/fixed-dist-ai-e2e.log` |

\* In P8 under `corrected-d3.diff`, `UPLOADED` misses `0/40` even at 0 ms delay; `CREATED` misses `40/40` only because `40_bisq.yml`'s 5-field v2 `CREATED` rewrite rule does not match Tor's 4-field v3 `CREATED` event and rewrites it to empty.

## Commit message, `pr-body.md`, and process checks

1. **`commit-msg.txt` paragraph 3 must match the corrected mechanism** (and per standing rules, run final user-facing prose through an Opus 5.5 subagent before committing/posting):
   - Replace paragraph 3 (`"A lookup is recorded before HSFETCH is sent..."`) with:
     ```
     While a client has an ADD_ONION or HSFETCH command in flight, HS_DESC
     delivery for that client waits for Tor's reply, and an HSFETCH target is
     recorded only when Tor replies 250. That avoids losing an immediate
     event without exposing addresses from refused lookups. Only the last
     1000 lookups per client are kept.
     ```
   - Everything else in `commit-msg.txt` is accurate (including which events pass each profile, the two protocol residuals P3 and P13, Whonix commit style, plain English, and omitting AI/Co-authored-by trailers in the commit message to match commit 1 while keeping `Written with AI assistance.` in the PR body).
2. **`pr-body.md` accuracy nits:**
   - Paragraph 1 says `"restricts opt-in profiles (40_onionshare.yml, 40_bisq.yml) against cross-VM onion control / DisableNetwork=1 ... (22/22 tests pass)"`. Commit 1 (`9a658c5451b4`) did not edit `40_onionshare.yml`; it isolated `DEL_ONION` and `GETINFO onions/current` per client IP and turned `SETCONF DisableNetwork=1` into a no-op in `usr/lib/onion-grater` (plus updated `40_bisq.yml`). Reword that clause so a reviewer doesn't look for `40_onionshare.yml` in the diff, and drop or name what `"22/22 tests"` refers to so it doesn't clash with paragraph 4's test counts.
3. **New standing rule 6a (2026-12-12 `AGENTS.md` update — end-to-end Whonix gateway proof & public log permalinks):**
   - `pr-body.md` currently states `"Not tested on a real Whonix gateway or with the real apps"` and has no links to raw logs/traces in `faycalbaklouti/qubes-os-security-lab`.
   - Under today's updated standing rule (`6a`), before pushing/updating PR #16 as ready-for-review, either install the patched `onion-grater` in a live `sys-whonix` + two Whonix-Workstation qubes in the Qubes 4.3.2 lab and link the before/after raw trace permalinks in `pr-body.md`, or convert/keep the PR as a draft if end-to-end gateway testing is blocked. Also PGP-sign the commit (`git commit --amend -S`) to match commit 1.
