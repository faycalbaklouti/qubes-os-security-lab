# Context: same-model retries in refusal-fallback.ts (2026-12-17.4 -> 2026-12-21.1)

Round 3, the last round, on the final tree d2376362 (file sha256 fffa64f0). The diff has two commits
(`patches/0001-*`, `patches/0002-*`). The answers to rounds 1 and 2 are in `round-1-RESPONSES.md` and
`round-2-RESPONSES.md`. Since round 2, `advance()` passes `onPrimary` to `resendContent()`, so the primary-model
comparison happens once. Round 2's remaining block, on whether commit 1 should exist, goes to the owner with both
options (round-2 responses, B1). This round is asked for the verdict on the shape of this tree.

The file is our own omo/senpi extension, kept in the tracker repository under `ops/omo/extensions/`. It re-runs a turn
that a model declined (a policy refusal, a provider safety stop, or a short written refusal) on the next model of a
configured chain. The diff is `refusal-primary-retries.diff`; the whole new file is `refusal-fallback.ts`.

## The request

The user (21 Dec): "can also just retry requests until pass". The provider's cyber safeguard ("Cyber safeguards flagged
this message") declines many legitimate audit turns, and these declines are often spurious. Today a declined turn goes
straight to the chain. On a writer lane (own model Opus 5.5, chain of the two Opus routes plus Fable), `sameModel()`
drops both Opus routes, so a decline is never re-sent at all. The brief asked for:

1. A config key `primaryRetries` (integer, default 0) and the environment override `REFUSAL_FALLBACK_PRIMARY_RETRIES`.
   When the episode's primary declines a turn, re-run it on the primary, at its level, up to that many times, through
   the existing re-run path, and only then walk the chain, which keeps leaving the primary out.
2. The retries count inside one episode: no extra episode for `stayAfterEpisodes`, never a stay on the primary.
3. They apply to every decline kind, and every chain retry after `retryDelaysMinutes` starts with them as well.
4. Default 0 keeps today's sends and switches byte for byte. Header config list and the logged version updated.

## Design

- The retries are rungs. `rungsFor()` builds an episode's rung list for both builders, `handleDecline()` (new episode)
  and `fireRetry()` (chain retry). It replaces their two copies of the chain filter. The list is `primaryRetries`
  copies of the primary at its level, then the chain without the primary and the model that declined. During a stay
  the declining model is the stay's rung, not the primary, so those turns get no same-model retries. That is today's
  behaviour, and the brief applies the retries only when the primary declines.
- `advance()` stays the only re-run path. For a rung on the primary it leaves `episode.rung` unset. So `finish()`
  starts no stay, `restore()` doesn't switch back, and the saved state carries no rung, so a restart doesn't
  "switch back" either. The note sent to the model and the UI notice say "runs again".

## senpi 5.1.160 facts this depends on (read in the binary's bundled source)

1. `PolicyRefusalStreak.refused()`: a second policy refusal by the same model, with a different last user input, sets
   `blocked`, and the session adds a `blocked_by_history` hold.
2. `sendUserMessage(content, options, claim, inputOrigin = "extension")`: while `_engineTurnHold.held`, extension
   input becomes a held custom message and doesn't start a run.
3. `pi.setSessionModel` -> `session.setSessionModel` -> `_setModel` -> `_switchActiveModel` -> `_clearBlockedByHistory()`.
   No same-model shortcut exists; the only early exits are auth and compaction deferral.

So a same-model re-run keeps its `setSessionModel` call. Without it, the second re-send would wait for a person.

## Evidence

- `bun test` with a fake ExtensionAPI and context, on bun's fake clock. Output files: `test-output-new.txt` (11 pass),
  `test-output-before.txt` (the unchanged file passes the primaryRetries-0 test and fails the 10 others),
  `test-output-prefix.txt` (the pre-fix commit fails only the correction-run test), and
  `test-output-mutant-default1.txt` (a copy whose default is 1 fails only the primaryRetries-0 test). That test runs one
  scenario on both files and compares every switch, send (hashed in full), state entry and notice. The scenario covers
  a chain walk, a written refusal, a stay, a decline during the stay, the stay's end, a chain retry and a doubled stay.
- Real runtime, `e2e-summary.txt`: `omo --mode rpc --no-extensions -e <extension> -e refusal-sim.ts`, chain
  `refusal-sim/answerer`, `REFUSAL_FALLBACK_PRIMARY_RETRIES=3`.
  - A typed refusal and the cyber safeguard error: 3 same-model retries ran, with no hold, then the chain model.
  - A model that declines once: answered on the first retry, no chain model.
  - Primary retries 0, and the unchanged file: straight to the chain model.

## Known interaction (pre-existing race, more frequent with this change), fixed in commit 2

Commit 2 (`startedByCorrection()` and one early return in `agent_end`): while an episode is active, a run whose first
input is senpi's correction counts for nothing, so the episode waits for its own re-send. `agent_end.messages` holds
only the current run, starting message first, so a correction injected inside our own re-send's run still counts as
ours. After the fix, the real written-refusal run ends one episode with no stay (`e2e-summary.txt`). A new unit test
fails on the pre-fix commit (`test-output-prefix.txt`) and passes now.

What round 1 saw, before the fix:

- **What happened.** `refusal-sim/softrefuser` writes the same refusal sentence every time. After the second identical
  reply, senpi's repetitive-turns rule queues a corrective nudge (a custom `ttsr-injection` message). That nudge runs
  before the extension's deferred re-send. The episode counts whichever run comes next, and once the chain model had
  answered the nudge, the episode finished. The queued re-send, whose note names the chain model, then ran on the
  primary, declined, and opened a second episode, which started a stay.
- **Scope.** The unchanged file shows no nudge on the same model (0 `ttsr-injection` events), because it never asks
  the same model twice. Hard refusals write no reply text and never triggered the rule.
- **Round 1's plan** was a follow-up. Commit 2 now fixes the part this change makes frequent: senpi correction runs.
  Other runs that slip in before a deferred re-send (a goal continuation, a monitor wake) still count toward the
  episode, as they do today; that stays a follow-up.

## Question for the reviewer

This is a code-shape review of a reliability change in our own session tooling. Does any default-0 path change in what
the extension sends or switches, beyond the correction-run fix described above? Does the diff duplicate state or logic
that one place should own? Is anything in the diff not needed for the two commits' stated behaviour?
