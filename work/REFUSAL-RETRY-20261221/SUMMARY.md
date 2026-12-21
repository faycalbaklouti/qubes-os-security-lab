# REFUSAL-RETRY-20261221: same-model retries in refusal-fallback

**Held for an owner decision; nothing is installed.** The change is built and tested: 11 unit tests pass, and the
real-runtime runs with the `refusal-sim` provider behave as the brief asks. But the shape review by GPT 6.3 Astra
blocked commit 1 in all three rounds. Its only remaining objection is that the same-model switch clears senpi's
refusal hold. The council allows no fourth round, and the brief installs only after a ship verdict. So aws2 still runs
2026-12-17.4 with its config unchanged, no smoke lane was started, and the workstation copy is untouched. The owner's
options are under Review below.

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
| unchanged 2026-12-17.4 (`test-output-before.txt`) | the default test passes, the 10 others fail |
| commit 1 alone (`test-output-prefix.txt`) | only the correction-run test fails |
| copy with default 1 (`test-output-mutant-default1.txt`) | only the default test fails |

- **The default test** runs one scenario on the unchanged copy and on the file under test, and compares every switch,
  send (hashed in full), state entry and notice. The scenario takes a chain walk, a written refusal, a stay, a decline
  during the stay, the stay's end, a chain retry and a doubled stay. So default 0 is byte-identical to 2026-12-17.4 on
  those paths. A run that senpi's correction starts during an episode is the one intended difference.
- **The other tests cover the brief's list:**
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
old and the new file, all from the stubs or already in the old file; none is new.

**Mechanical checks:** `style-check` on both commit messages gives 0 FAIL and 0 WARN. The shape check gives 0 FAIL and
one WARN, "68 changed non-test code lines". The reason is that about a quarter of them are comments and the header.
The rest are what the two behaviours need: the key, the variable, one rung builder that replaces two filters, the
same-model branch in `advance()` and `resendContent()`, and the correction check.

## Review (`council.py --kind shape`, critic openai/gpt-6.3-astra; records in `council/`)

- **Round 1 (tree c05704e2): shrink, 2 blocking.**
  - "Remove the retries": rejected, with the reasons in `council/round-1/RESPONSES.md`.
  - "One request counted as two episodes": accepted. I reproduced it on the real runtime and fixed it in commit 2.
  - A commit-message claim: fixed by commit 2.
- **Round 2 (tree e5bf1234): shrink, 1 blocking.** The critic accepts commit 2 as the smallest fix. It still blocks
  commit 1 because the same-model switch "deliberately clears Senpi's refusal hold to repeat policy-rejected requests
  without human intervention". One non-blocking point, the duplicated primary-model comparison, is fixed.
- **Round 3 (tree d2376362, final): shrink, 1 blocking.** "Remove commit 1 in full. This is my only remaining
  blocking objection." The rest is clean: state has one owner, no duplication is left, no test only exercises a guard,
  and commit 2 is accepted. One gap is noted: commit 2 has no test of its own at `primaryRetries` 0, which matters only
  for option C.

senpi's own docs (`docs/rpc.md`, senpi#8003) back the critic's reading. The hold means "the session's earlier history
is what the model's provider refuses", a model switch clears it, and the documented way to continue on the same model
is `new_session`. The brief asks for exactly the same-model retries the critic objects to, so this is the owner's
decision:

- **A (built, tests pass):** up to `primaryRetries` re-runs on the same model per attempt. Each calls `setSessionModel`
  on that model and so clears senpi's hold, which matches the user's "retry requests until pass".
- **B (respects the hold):** re-send on the same model without that call. senpi allows one such re-send, because the
  hold starts only at the second refusal. A second one would be held until a person answers, so `primaryRetries`
  would in effect be capped at 1 per attempt, and each chain retry would again start with one re-send. This is a
  small change in `advance()` plus a cap in `rungsFor()`, but it narrows the brief, so I didn't make it without the
  owner.
- **C (the critic's choice):** ship commit 2 alone, with no same-model retries. That needs one more test first, at
  `primaryRetries` 0: a correction run answered on the chain model must not switch back before the re-send runs.

Whichever option is chosen, the new code (B, or C's test) needs its own review by another family. Only after a ship
verdict does the install below apply.

## Install: not done, steps ready

These are the brief's aws2 steps, for the orchestrator to run as root on aws2 once option A is approved. The backups
go next to the config, because senpi auto-loads every `.ts`, `.js`, `.mts` and `.mjs` file in `extensions/` and
reports other files there.

```sh
cd /root/.omo/agent
sha256sum extensions/refusal-fallback.ts   # expected 2b255bb5a8d17eb75e051283188453e1cc09f33d019836c10349d5a83ae52576
cp -p extensions/refusal-fallback.ts refusal-fallback.ts.bak-20261221
cp -p refusal-fallback.json refusal-fallback.json.bak-20261221
scp aws:/srv/qubes-lab/runs/completion-20261212/REFUSAL-RETRY-20261221/refusal-fallback.ts refusal-fallback.ts.new-20261221
sha256sum refusal-fallback.ts.new-20261221   # expected fffa64f076d94a4e3417b2f790284fd781a331c3c54e5302046eecbdd462ceac
chmod 644 refusal-fallback.ts.new-20261221 && mv refusal-fallback.ts.new-20261221 extensions/refusal-fallback.ts
python3 - <<'PY'
import json, os
path = "/root/.omo/agent/refusal-fallback.json"
config = json.load(open(path))
config["primaryRetries"] = 3
open(path + ".new", "w").write(json.dumps(config, indent=2) + "\n")
os.replace(path + ".new", path)
PY
```

Then start one throwaway lane from the workstation with `remote_lane.sh` and a one-line prompt that writes STATUS.
In that lane's session file, `grep '"refusal-fallback.loaded"' /root/.omo/agent/sessions/--srv-lanes-<LANE>--/*.jsonl`
must show `"version":"2026-12-21.1"` and `"primaryRetries":3`, and its `err.log` must have no extension error.

One caution: the orchestration facts (13 Dec) say senpi's config-reload watches `~/.omo/agent/extensions` and reloads
a session at its next idle edge. Running lanes may therefore pick up the new file without a restart. If they must keep
2026-12-17.4, check that before installing. The workstation steps are in INSTALL-WORKSTATION.md.

## Follow-ups, not in this diff

- The extension leaves its 60-second goal poll interval running after `session_shutdown`. senpi reports "left handles
  open ... 1 timer" on the old and the new file alike.
- Runs other than senpi corrections that slip in before a deferred re-send, such as a goal continuation or a monitor
  wake, still count toward the episode, as before.
- Not seen in any run: if senpi ever started a correction run before `agent_settled` after our re-send declined, that
  decline would be dropped and the episode would wait for the next input. senpi settled before every correction run in
  the traces (`e2e/new-softrefuser.jsonl`).
- The header's config list doesn't name `homeModel`, which predates this change.

## Models per step (from this lane's transcript `out.jsonl`)

All 73 assistant messages of this lane came from `anthropic/claude-opus-5-5`. No refusal fallback answered any part,
and the 2 errors were transient `api_error` responses, not refusals.

| Step | Model |
|---|---|
| Reading the extension and senpi's bundled source, design | Claude Opus 5.5 |
| Code, both commits | Claude Opus 5.5 |
| Unit tests, real-runtime driver, all runs | Claude Opus 5.5 |
| Shape review, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`; council.py records the actual model `gpt-6.3-astra` each round) |
| Responses to the review, SUMMARY.md, INSTALL-WORKSTATION.md, commit messages | Claude Opus 5.5 |

## Checks on the lane notes

`style-check --kind issue` on this file and on INSTALL-WORKSTATION.md (`review/style-check-*.md.txt`) fails only rules
for public texts. The failures are model names, host names, the lane ID and the missing disclosure trailer, and the
brief requires exactly those facts in these internal notes. Nothing from this lane is queued or published, so no text
for a public post exists here.

## Files

| Path | Content |
|---|---|
| `refusal-fallback.ts` | the reviewed file, version 2026-12-21.1 |
| `refusal-fallback.before.ts` | the unchanged 2026-12-17.4, used by the default test |
| `refusal-primary-retries.diff`, `patches/` | the diff and the two commits |
| `test/` | the test and its four outputs |
| `refusal-fallback.prefix.ts`, `mutant-default1.ts` | the copies the two failing arms ran on |
| `e2e/` | the real-runtime driver, the sim provider copied from the tracker, raw RPC events (system-prompt events dropped) |
| `review/` | the review context, commit messages, style-check outputs, council logs, `e2e-summary.txt` |
| `council/` | the council rounds with their responses (also in `COUNCIL/REFUSAL-RETRY-20261221/` on the lab host) |
| `typecheck/` | the type-check setup and output |
| `senpi-source/` | excerpts of senpi's bundled source behind the runtime facts |
| `INSTALL-WORKSTATION.md` | the exact steps for the workstation copy |
| `LANE-NOTES.md` | skills loaded, the owner note, the runtime facts |
