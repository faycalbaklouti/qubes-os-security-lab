VERDICT: accept

Independent second-family review of `R/MODEL-ROUTING-20261222/` (`src/`, `out/`, `PATCH.diff`, `test-output.txt`, `SUMMARY.md`). All security and policy invariants hold, `PATCH.diff` reproduces `out/` from `src/` byte-for-byte, all 6 modified shell scripts pass `bash -n` and ShellCheck with zero new warnings, and all 134 tests pass independently on `aws2`.

## 1. Second-Family Provenance

- Author lane `MODEL-ROUTING-20261222` (`lane.conf`: `openai/gpt-6.3-astra high`): parsed `/srv/lanes/MODEL-ROUTING-20261222/out.jsonl` (30,668 lines). All 86 assistant `message_end` events ran on `provider=openai`, `model=gpt-6.3-astra` (85 `toolUse`, 1 `stop`; 0 fallback turns). The only 2 non-JSON lines are the driver's initial `>> {"id": "p0", ...}` echo on line 1 and the final `## driver end: STATUS done: ...` line on line 30656.
- Reviewer lane `MODEL-ROUTING-REV-20261222` (`lane.conf`: `ai-gateway/gemini/gemini-4-neon xhigh`, `PI_MODEL=gemini/gemini-4-neon`): all assistant turns ran on `provider=ai-gateway`, `model=gemini/gemini-4-neon` (Google Gemini family, independent of OpenAI).
- Artifact parity: `diff -rq` confirmed `R/MODEL-ROUTING-20261222/{src,out,PATCH.diff,test-output.txt,SUMMARY.md}` on `aws` (`xenlab`, boot_id `843bd23c-1911-4b25-977e-80b053fa9928`) matches `/srv/lanes/MODEL-ROUTING-20261222/` on `aws2` (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) with zero differences.

## 2. Security and Policy Invariant Checks

- **Zero active `claude-fable-5-1` probing or fallback entries:** Verified across `fable_gate.sh`, `run_lane2.sh`, `lane_exit_watch.sh`, and `docs_loop.sh`. `fable_gate.sh` sets `WRITERS="anthropic/claude-opus-5-5 ai-gateway-anthropic/claude-opus-5-5"`. `run_lane2.sh` removes `claude-fable-5-1` from `chain_without()` and `REFUSAL_FALLBACK_CHAIN`, rejects `claude-fable-5-1` if it ever appears in `.fable.state` (`FWM` regex allows only `(ai-gateway-)?anthropic/claude-(opus-5-5|fable-5-2)`), and rewrites legacy queued `*claude-fable*` (other than `claude-fable-5-2`) to `anthropic/claude-opus-5-5`. Only `docs_publish.py`'s `WRITERS` display map retains `'claude-fable-5-1': 'Claude Fable 5.1'` for reading historical council logs and existing tests (`test_docs_publish.py`, `test_docs_publish_parts.py`).
- **Gemini strictly forbidden on both `writer` and `prose-writer` lanes:**
  - `run_lane2.sh`: refuses Gemini primaries with exit 2 (`Disallowed writer model`) before creating `started.at`, refuses verifier family switches when `writer` or `prose-writer` exists (`exit 2`), and excludes Gemini from both `writer` and `prose-writer` `REFUSAL_FALLBACK_CHAIN` values.
  - `writer_gemini_guard.py`: enforces `allowed(model, prose)` whenever either `writer` or `prose-writer` exists, flagging Gemini turns on both (and failing closed on empty/missing `model` fields; scanned 120 recent real `out.jsonl` logs on `aws2` and confirmed 0 non-error assistant messages have empty/missing `model`).
  - `docs_publish.py`: rejects Gemini council authors (`ai-gateway/gemini/gemini-4-neon`, `gemini-4-carbon`, mixed lists) and continues running `gemini_text_check.py` (verified in tracker `ops/tools/gemini_text_check.py`: allows Claude and OpenAI while blocking lines written by Gemini tool calls).
- **Code-writer lanes (`writer` without `prose-writer`) strictly Claude-only:**
  - `run_lane2.sh`: rejects OpenAI (`openai/gpt-6.2-sol`, `openai/gpt-6.3-astra`), Gemini, and unknown primaries (`exit 2`); sets `REFUSAL_FALLBACK_CHAIN` to `anthropic/claude-opus-5-5:max,ai-gateway-anthropic/claude-opus-5-5:max,ai-gateway-anthropic/claude-fable-5-2:max`; never switches to OpenAI when `FST=down`.
  - `writer_gemini_guard.py`: rejects `gpt-6.3-astra`, `gpt-6.2-sol`, Gemini, and unknown models when `prose-writer` is absent.
  - `remote_lane.sh`: rejects any extra input file whose basename is `prose-writer` (`exit 2`), and for `WRITER_LANE=1` without `PROSE_WRITER_LANE=1` runs `test ! -e /srv/lanes/$LANE/prose-writer && touch /srv/lanes/$LANE/writer` under `set -eu`.
  - `lane_queue.py`: explicitly pops `PROSE_WRITER_LANE` from child `env` before launching so a parent env cannot promote a code writer.
- **`prose-writer` compatibility and boundaries:**
  - `remote_lane.sh` and `lane_queue.py`: setting `PROSE_WRITER_LANE=1` (or `prose-writer` queue flag) touches both `/srv/lanes/$LANE/writer` and `/srv/lanes/$LANE/prose-writer`, keeping `prejudge_launcher.py`'s `[ -e /srv/lanes/$L/writer ]` check working untouched.
  - `docs_loop.sh`: passes `WRITER_LANE=1 PROSE_WRITER_LANE=1`, switches `model=openai/gpt-6.2-sol think=high` when `fable.state` is fresh `down` (`0 <= age < 1800`), and matches the updated launch receipt.
  - `run_lane2.sh`, `writer_gemini_guard.py`, and `docs_publish.py`: allow `claude-*` plus exact `(?:(?:ai-gateway-responses/)?openai/)?gpt-(?:6\.3-astra|6\.2-sol)`, matching the live model IDs in `/root/.omo/agent/models.json` and `/root/.omo/agent/settings.json` (`gpt-6.3-astra` / `gpt-6.2-sol` on `openai`, `openai/gpt-6.3-astra` / `openai/gpt-6.2-sol` on `ai-gateway-responses`), while rejecting `ai-gateway/openai/...`, `openrouter/openai/...`, `gpt-6.2-sol-preview`, `gpt-6x3-astra`, Gemini, and unknown strings.
- **Anthropic-down holding without breaking OpenAI/Gemini lanes or non-writer verifiers:**
  - `lane_queue.py` and `lane_exit_watch.sh`: hold all `*claude*` lanes without `prose-writer` (including `*-ver` and `*-XFAM` verifiers, avoiding dead-Opus retry churn and avoiding blind cross-family switches that could collide with a finder's family) while `fable.state` is fresh `down` (`0 <= age < 1800`). OpenAI and Gemini lanes launch and resume normally; explicit `prose-writer` Claude lanes switch to `openai/gpt-6.2-sol high` (`lane_exit_watch.sh` preserves the original model in `lane.conf` so later resumes after recovery return to Claude).
  - Non-writer verifiers on `run_lane2.sh`: verified both `exclude_family=google` + `FST=down` and `FOO-ver` (finder on `google`) + `FST=down` strip Claude from `REFUSAL_FALLBACK_CHAIN` and set `SENPI_NO_FALLBACK=1` rather than restoring the excluded family.
- **`docs_publish.py` author regex and `style-check` compatibility:**
  - Regex uses positive lookaheads (`anthropic/(?=claude-)` and `openai/(?=gpt-)`) so cross-provider forms (`anthropic/gpt-6.2-sol`, `openai/claude-opus-5-5`) fail.
  - Verified `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo faycalbaklouti/qubes-os-security-lab -` passes (0 failures, 0 warnings) on generated commit messages crediting `GPT 6.2 Sol` and `GPT 6.3 Astra and Claude Opus 5.5`.
  - Verified `/srv/lanes/council.py` maps `gpt` to `openai` in `family()`, so a GPT-authored prose council picks non-OpenAI critics automatically.
- **Shell quoting, `set -u` safety, and `OMO` binary on `aws2`:**
  - `/root/.omo/binary-runtime/5.1.160/omo` exists and is executable on `aws2` (`5.1.160` docs confirm `--no-model-fallback` and `--no-tools` support; `run_lane_rpc.py` already uses `5.1.160`).
  - Tested `run_lane2.sh` (`set -u`) across 14 `.fable.state` variants (missing, empty, 1-token, 2-token, no-trailing-newline, future timestamp, non-numeric timestamp, leading-zero timestamp, `-`, gateway Opus, Fable 5.2, stale Fable 5.1) x 4 lane kinds (56 combinations): 0 unbound-variable errors and correct routing in every case.
  - ShellCheck on all 6 `.sh` files showed 0 new warnings and resolved 2 pre-existing warnings (`SC2155` in `run_lane2.sh`, `SC2034` in `writer_gemini_guard.sh`).

## 3. Independent Verification Results

Executed on `aws2` (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) in scratch `/srv/lanes/MODEL-ROUTING-REV-20261222/work/`:

- `patch -p1 --forward -i PATCH.diff` against a copy of `src/` followed by `diff -ruN` against `out/`: exit 0, 0 differences.
- `bash -n` on `docs_loop.sh`, `fable_gate.sh`, `lane_exit_watch.sh`, `remote_lane.sh`, `run_lane2.sh`, `writer_gemini_guard.sh`: all 6 exited 0.
- `unshare -m` private bind of tracker `ops/tools/gemini_text_check.py` (sha256 `010cd738ebb7278a4afa9260ced707f168fd6ae1b1f592000c6ca88b73f3306d`) + `python3 -B -m pytest -p no:cacheprovider -v test_docs_publish.py test_docs_publish_parts.py test_model_routing.py`: **134 passed in 1.63s** (exit 0).
- Additional adversarial probes in a temporary sandbox verified `.fable.state` boundary/malformed inputs under `set -u`, `FOO-ver` google-finder + `FST=down`, `fable_gate.sh` both-down transition, `writer_gemini_guard.py` empty/missing model fail-closed behavior and aggregator rejection, and `lane_queue.py` env isolation.

## 4. Non-Blocking Follow-Up Notes

None of these block installation; noting them for future hardening:

1. **`lane_exit_watch.sh` lines 59 and 64 (`FABLE_RESUME_CAP`):** The post-outage resume throttle still matches `case "$model" in *fable*)` instead of `*claude*`. Because `claude-opus-5-5` lanes are now also held during Anthropic outages (currently 24 active writer lanes on `aws2`), recovering from an outage will resume all held Opus lanes in one 2-minute pass instead of pacing them at `FABLE_RESUME_CAP=8`.
2. **`run_lane2.sh` line 87 and `writer_gemini_guard.py` line 10 (Claude route tightness):** Both check the basename prefix `claude-*`, which cleanly blocks all Gemini, OpenAI, and unknown models, and is stricter than the prior `'claude' in last` check. Matching `^((ai-gateway-)?anthropic/)?claude-(opus-5-5|fable-5-2)$` in `run_lane2.sh` (as line 74 already does for `$FWM`) would also block non-writer Claude tiers (`claude-sonnet-5-5`) or aggregator-prefixed Claude strings when `FST != up`.
3. **`lane_queue.py` line 74 (`WRITER_LANE` env hygiene):** `env.pop('PROSE_WRITER_LANE', None)` prevents a parent `PROSE_WRITER_LANE=1` from leaking into code-writer lanes, while pre-existing `WRITER_LANE` is not popped (only matters if `lane_queue.py` is started with `WRITER_LANE=1` in the environment).
4. **Dead `lanes4` host entries:** `writer_gemini_guard.sh` cleanly moved to `HOSTS=${WRITER_GUARD_HOSTS:-aws2}` as requested; `fable_gate.sh` (line 30), `lane_exit_watch.sh` (line 22), and `lane_queue.py` (line 9) retain pre-existing `lanes4` entries (non-fatal, up to 15 s SSH timeout per pass).
