# REFUSAL-RETRY-20261221: same-model retries in refusal-fallback

**Installed on aws2 by owner decision.** aws2 runs 2026-12-21.1 since 02:18:20Z on 21 Dec, and its config has had
`"primaryRetries": 3` since 02:18:31Z. The shape review by GPT 6.3 Astra blocked commit 1 in all three rounds,
because each same-model retry clears senpi's refusal hold. The owner chose to ship it as built ("few retries ok", see
Review). The installed file is the reviewed tree byte for byte, the 11 unit tests pass on it, and a throwaway lane
loaded it with `primaryRetries` 3 and no error. Running lanes didn't keep the version they had loaded: senpi
hot-reloaded the new file into four of them (see Install). The workstation copy is untouched, and its steps are in
INSTALL-WORKSTATION.md.

## What changed

Version `2026-12-21.1`, two commits on top of the installed `2026-12-17.4`. The final tree is `d2376362`, and
`refusal-fallback.ts` has sha256 `fffa64f076d94a4e3417b2f790284fd781a331c3c54e5302046eecbdd462ceac`. The diff is
`refusal-primary-retries.diff`, with each commit under `patches/`.

1. **Retry a declined turn on its own model** (`79b52e1`). A new config key `primaryRetries` (default 0) and the
   override `REFUSAL_FALLBACK_PRIMARY_RETRIES` set how many times. When the episode's primary declines a turn, it runs
   again on the primary, at its level, up to that many times, before the chain. Each chain retry after
   `retryDelaysMinutes` starts the same way.
   - The retries are rungs in front of the chain, which still leaves the primary out. One helper, `rungsFor()`,
     replaces the two chain filters in `handleDecline()` and `fireRetry()`.
   - `advance()` stays the only re-run path. A re-run on the primary leaves `episode.rung` unset, so it adds no
     episode, never starts a stay, and never switches "back".
   - The note and the notice say "runs again". The loaded entry records `primaryRetries`, and the header lists the key
     and the variable.
   - During a stay the declining model is the stay's rung, not the primary, so those turns get no same-model retries.
     That is today's behaviour.
2. **Ignore senpi correction runs in an episode** (`c7009df`). senpi's repetitive-turns rule answers two identical
   replies with its own correction run. That run came before the extension's deferred re-send and was taken for the
   re-run. In the real runtime this turned one written refusal into two episodes and a stay. While an episode is
   active, such a run now counts for nothing, and the episode waits for its own re-send. The fix applies at
   `primaryRetries` 0 too, but only when a correction run comes during an episode.

A re-run on the same model still calls `setSessionModel` on it, and this is the point the review disputes (see
Review). senpi 5.1.160 holds automatic turns under a `blocked_by_history` hold after two policy refusals in a row on
one model for different inputs. While the hold is live, extension input is turned into held messages. Every
`setSessionModel` clears the hold, with no same-model shortcut (`senpi-source/` has the bundled-source excerpts). So
without that call, the second re-send would wait for a person.

## Evidence

**Unit tests:** `test/refusal-fallback.test.ts`, bun 1.4.4, fake ExtensionAPI and context, fake clock. Outputs are in
`test/`.

| File under test | Result |
|---|---|
| new file (`test-output-new.txt`) | 11 pass |
| the file installed on aws2, after the install (`test-output-installed.txt`) | 11 pass |
| unchanged 2026-12-17.4 (`test-output-before.txt`) | the default test passes, the 10 others fail |
| commit 1 alone (`test-output-prefix.txt`) | only the correction-run test fails |
| copy with default 1 (`test-output-mutant-default1.txt`) | only the default test fails |

- The default test runs one scenario on the unchanged copy and on the file under test, and compares every switch,
  send (hashed in full), state entry and notice. The scenario takes a chain walk, a written refusal, a stay, a decline
  during the stay, the stay's end, a chain retry and a doubled stay. So default 0 is byte-identical to 2026-12-17.4 on
  those paths. A run that senpi's correction starts during an episode is the one intended difference.
- The other tests cover the brief's list:
  - a primary that passes on its 2nd retry uses no chain model;
  - a primary that keeps declining reaches the chain after 2 retries, for each decline kind (usage-policy refusal,
    cyber safeguard error, provider safety stop, written refusal);
  - chain retries start on the primary too;
  - retries add no episode, so the stay still starts with the 2nd declined turn;
  - an answer on a same-model retry starts no stay;
  - the environment override beats the config key;
  - a correction run neither ends nor moves an episode.

**Real runtime:** `review/e2e-summary.txt`, raw RPC events in `e2e/`. Each run used omo 5.1.160
`--mode rpc --no-session --no-extensions` with only the extension and the tracker's `refusal-sim` provider loaded,
chain `refusal-sim/answerer`. `~/.omo/agent/settings.json` and `refusal-fallback.json` were unchanged after every run
(sha256 compared).

| Primary (`primaryRetries`) | New file | Unchanged file |
|---|---|---|
| typed refusal (3) | 3 retries on the same model, no hold, then the chain model; one episode | straight to the chain model |
| cyber safeguard error text (3) | same as the typed refusal | not run |
| declines once (3) | answered on retry 1, no chain model | not run |
| identical written refusal (3) | 3 retries; senpi's 3 correction runs ignored; chain model answers the re-send; one episode, no stay | straight to the chain model, no correction run |
| typed refusal (0) | straight to the chain model | same |

Before commit 2, the written-refusal run had 2 episodes and a stay.

**Type check:** `bun check` (`typecheck/`, with `any` stubs for the senpi types). It gives the same 8 messages on the
old and the new file. All of them come from the stubs or were already in the old file, so none is new.

**Mechanical checks:** `style-check` on both commit messages gives 0 FAIL and 0 WARN. The shape check gives 0 FAIL and
one WARN, "68 changed non-test code lines". The reason is that about a quarter of them are comments and the header.
The rest are what the two behaviours need: the key, the variable, one rung builder that replaces two filters, the
same-model branch in `advance()` and `resendContent()`, and the correction check.

## Review (`council.py --kind shape`, critic openai/gpt-6.3-astra; records in `council/`)

- Round 1 (tree c05704e2): shrink, 2 blocking.
  - "Remove the retries": rejected, with the reasons in `council/round-1/RESPONSES.md`.
  - "One request counted as two episodes": accepted. I reproduced it on the real runtime and fixed it in commit 2.
  - A commit-message claim: fixed by commit 2.
- Round 2 (tree e5bf1234): shrink, 1 blocking. The critic accepts commit 2 as the smallest fix. It still blocks
  commit 1 because the same-model switch "deliberately clears Senpi's refusal hold to repeat policy-rejected requests
  without human intervention". One non-blocking point, the duplicated primary-model comparison, is fixed.
- Round 3 (tree d2376362, final): shrink, 1 blocking. "Remove commit 1 in full. This is my only remaining
  blocking objection." The rest is clean: state has one owner, no duplication is left, no test only exercises a guard,
  and commit 2 is accepted. One gap is noted: commit 2 has no test of its own at `primaryRetries` 0, which matters only
  for option C.

The senpi docs (`docs/rpc.md`, senpi#8003) back the critic's reading. The hold means "the session's earlier history
is what the model's provider refuses", a model switch clears it, and the documented way to continue on the same model
is `new_session`. The brief asks for exactly the same-model retries the critic objects to, so I put three options
to the owner:

- A (built and tested, the owner's choice): up to `primaryRetries` re-runs on the same model per attempt. Each calls
  `setSessionModel` on that model and so clears the senpi hold. This matches what the user asked for: "retry requests
  until pass".
- B (respects the hold): re-send on the same model without that call. senpi allows one such re-send, because the
  hold starts only at the second refusal. A second one would be held until a person answers, so `primaryRetries`
  would in effect be capped at 1 per attempt, and each chain retry would again start with one re-send. This is a
  small change in `advance()` plus a cap in `rungsFor()`, but it narrows the brief, so I didn't make it without the
  owner.
- C (the critic's choice): ship commit 2 alone, with no same-model retries. That needs one more test first, at
  `primaryRetries` 0: a correction run answered on the chain model must not switch back before the re-send runs.

**Owner decision (21 Dec, relayed by the orchestrator).** Asked to choose between A, B and C, the user answered:
"few retries ok". The orchestrator's resume note reads this as: ship option A as built (2026-12-21.1, tree
`d2376362`, both commits), with a small number of same-model retries, and "a few" means 3. The user knowingly accepts
that each same-model retry clears senpi's refusal hold. That is the owner's call on the one point the shape review
blocked. The review's other points were clean, and commit 2 was accepted. Option A needs no code after round 3, so no
further review round was due: the installed file is the round-3 tree byte for byte.

## Install on aws2: done

I ran the brief's steps as root on aws2 (boot_id `e8ad5338`) and checked each one before the next. The commands and
their output are in `install/install-log.txt`.

| Step | Time (UTC) | Result |
|---|---|---|
| Back up the file and the config next to the config, outside `extensions/` | 02:18:00 | `refusal-fallback.ts.bak-20261221` (2026-12-17.4, `2b255bb5...`) and `refusal-fallback.json.bak-20261221` (`d6d56745...`) |
| Fetch the file from this lane dir, compare it with tree `d2376362`, move it into `extensions/` | 02:18:20 | sha256 `fffa64f0...`, `VERSION = "2026-12-21.1"` |
| Add `"primaryRetries": 3` to `refusal-fallback.json` with an atomic replace | 02:18:31 | that key is the only difference from the backup; new sha256 `d8779b04...` |
| Rerun the unit test on the installed file | 02:20:47 | 11 pass (`test/test-output-installed.txt`) |
| Check the install again after the second run stopped: hashes, backups, unit test | 02:48:05 | same hashes, 11 pass (`test/test-output-installed-recheck.txt`) |

The backups sit next to the config because senpi auto-loads every `.ts`, `.js`, `.mts` and `.mjs` file in
`extensions/` and reports other files there.

**Throwaway lane.** `remote_lane.sh` runs on the workstation and reaches aws2 over ssh, so I ran its aws2 half here:
the existence check, `lane.conf`, a one-line `prompt.md`, and `run_lane2.sh` in a session of its own. The lane got only
the login variables a live lane runner starts with, so nothing of this session reached it (not its writer chain, not
its `PI_*` variables). REFUSAL-RETRY-SMOKE-20261221 ran on Claude Opus 5.5 (high). Its session logged
`"version":"2026-12-21.1"` with `"primaryRetries":3` at 02:19:17Z. It wrote STATUS `done` and ended at 02:20:26Z with
exit 0, and its `out.jsonl` has no extension error. Its `err.log` has two lines that lanes on the old version print
too: the `thread wake ... insecure_state_dir` notice and the open-timer message (first follow-up below). The lane isn't
in the workstation's `lane_hosts.map` or `lane_status.watch`. At 02:48 its files still showed exit 0 and STATUS
`done`, with no process left. Evidence: `install/smoke-lane.txt`.

**Running lanes reloaded the new file.** They don't keep the version they loaded: senpi 5.1.160 hot-reloads a changed
extension into a live session ("Hot-reloading: /root/.omo/agent/extensions/refusal-fallback.ts"). Four lanes that were
running at the install logged a second `refusal-fallback.loaded` entry in the same session file:

| Lane | Reloaded at (UTC) | `primaryRetries` | Afterwards |
|---|---|---|---|
| XL-003 | 02:18:23 | 0 | running at 02:22, still failing on a provider 404 for `claude-opus-5-5` that started at 01:50, before the install |
| XF44-0113 | 02:18:27 | 0 | STATUS done, exit 0 |
| XV-004 | 02:19:29 | 3 | STATUS done, exit 0 |
| XF44-0118 | 02:19:30 | 3 | STATUS done, exit 0 |

XL-003 and XF44-0113 reloaded in the 11 seconds between the new file and the config change. So they run the new code
with `primaryRetries` 0, which behaves like 2026-12-17.4 apart from commit 2's correction-run fix. I restarted
nothing. The reload caused no assistant error in these lanes. XL-003 showed `running` during the reload, then went
back to the `failed` state it had been in since 01:50:18Z. The lanes started after the install (XF44-0135 to 0138)
loaded `primaryRetries` 3. So on the workstation the config goes in before the file (INSTALL-WORKSTATION.md).
Evidence: `install/hot-reload.txt`.

This lane's second session was busy from the install until it stopped, and it never reloaded. The third session
started at 02:38:29Z and loaded `2026-12-21.1` with `primaryRetries` 3.

## Follow-ups, not in this diff

- The extension leaves its 60-second goal poll interval running after `session_shutdown`. senpi reports "left handles
  open ... 1 timer" on the old and the new file alike.
- Runs other than senpi corrections that slip in before a deferred re-send, such as a goal continuation or a monitor
  wake, still count toward the episode, as before.
- A case not seen in any run: senpi might start a correction run before `agent_settled`, after our re-send declined.
  The extension would then drop that decline, and the episode would wait for the next input. senpi settled before every
  correction run in the traces (`e2e/new-softrefuser.jsonl`).
- The header's config list doesn't name `homeModel`, which predates this change.

## Models per step (from this lane's transcripts)

All 82 assistant messages of the first run (`attempt-1/out.jsonl` on aws2) came from `anthropic/claude-opus-5-5`. No
refusal fallback answered any part, and the 2 errors were transient `api_error` responses
(`internalServerException`), not refusals. The second
run came after the owner decision (session `01a2965d`). It also ran only on Claude Opus 5.5, with no refusal and no
refusal fallback. It got 34 answers on the `anthropic` route, then 20 failed requests on that route and on the
`ai-gateway-anthropic` route. All 20 were transient proxy or connection failures: 18 proxy errors and one "all
tunnels failed" error, all with status 502, and one reset connection. They stopped the run before it copied its files to the lab host, and the
extension took no action on them. The third run (session `01a29676`) checked the
install again, copied the files and wrote STATUS. It ran on Claude Opus 5.5 only, first on the `anthropic` route and,
after provider failures, on the `ai-gateway-anthropic` route, with no refusal.

| Step | Model |
|---|---|
| Reading the extension and senpi's bundled source, design | Claude Opus 5.5 |
| Code, both commits | Claude Opus 5.5 |
| Unit tests, real-runtime driver, all runs | Claude Opus 5.5 |
| Shape review, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`; council.py records the actual model `gpt-6.3-astra` each round) |
| Responses to the review, SUMMARY.md, INSTALL-WORKSTATION.md, commit messages | Claude Opus 5.5 |
| Install on aws2, test rerun, throwaway lane start and check, reload check (resumed run) | Claude Opus 5.5 |
| The throwaway lane itself (2 assistant messages) | Claude Opus 5.5 |
| Updates to SUMMARY.md and INSTALL-WORKSTATION.md after the owner decision | Claude Opus 5.5 |
| Install re-check, last edits of both notes, copy to the lab host, STATUS (third run) | Claude Opus 5.5 |

## Checks on the lane notes

`style-check --kind issue` on this file and on INSTALL-WORKSTATION.md (`review/style-check-*.md.txt`) fails only rules
for public texts. The failures are the disclosure trailer, the title tag, model names and internal names: host names,
the lane ID, internal paths, our tool names and process words such as orchestrator. The brief requires exactly those
facts in these internal notes. The remaining warnings are about hashes, identifiers, commands and paths that the reader
must find or type, plus the title prefix and one sentence quoted from the senpi docs. Nothing from this lane is queued or published, so no
text for a public post exists here.

## Files

| Path | Content |
|---|---|
| `refusal-fallback.ts` | the reviewed file, version 2026-12-21.1 |
| `refusal-fallback.before.ts` | the unchanged 2026-12-17.4, used by the default test |
| `refusal-primary-retries.diff`, `patches/` | the diff and the two commits |
| `test/` | the test and its six outputs, the last two on the file installed on aws2 |
| `install/` | the aws2 install log, the throwaway lane's record, the reload check, the aws2 config after the install |
| `refusal-fallback.prefix.ts`, `mutant-default1.ts` | the copies the two failing arms ran on |
| `e2e/` | the real-runtime driver, the sim provider copied from the tracker, raw RPC events (system-prompt events dropped) |
| `review/` | the review context, commit messages, style-check outputs, council logs, `e2e-summary.txt` |
| `council/` | the council rounds with their responses (also in `COUNCIL/REFUSAL-RETRY-20261221/` on the lab host) |
| `typecheck/` | the type-check setup and output |
| `senpi-source/` | excerpts of senpi's bundled source behind the runtime facts |
| `INSTALL-WORKSTATION.md` | the exact steps for the workstation copy |
| `LANE-NOTES.md` | skills loaded, the owner note, the runtime facts |
