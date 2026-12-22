VERDICT: accept

Independent cross-family code review of `R/MODEL-ROUTING-BEDROCK-20261222/` (`staged/`, `diffs/`, `PATCH-SETTINGS.md`, `baseline/settings-patch.json`, `test_bedrock_routing.py`, `NOTES.md`, and `SUMMARY.md`) reviewed by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) against work authored by OpenAI GPT 6.3 Astra (`openai/gpt-6.3-astra`, `high`). All policy and model-family invariants hold, zero live-file regressions exist, all 8 unified diffs reproduce their staged files byte-for-byte with zero fuzz, and all 235 staged tests plus independent adversarial checks pass.

## 1. Policy and Model-Family Invariants

1. Bedrock Claude Opus 5.5 routing is accepted strictly as Claude Opus 5.5:
   - `staged/writer_gemini_guard.py`: `allowed()` uses `re.fullmatch` permitting only bare, `anthropic/`, `ai-gateway-anthropic/`, `ai-gateway-bedrock/bedrock/anthropic.`, and `ai-gateway-bedrock/bedrock/global.anthropic.` prefixes for `claude-opus-5-5` and `claude-fable-5-2`. `assistant_messages()` joins separate `provider` and `model` fields (`f'{provider}/{model}'` when `provider` is present and not already prefixed), matching OMO's real JSONL transcript format (`provider='ai-gateway-bedrock'`, `model='bedrock/global.anthropic.claude-opus-5-5'`) while preventing split-field spoofing (`provider='openrouter'`, `model='anthropic/claude-opus-5-5'` or `provider='aihubmix'`, `model='claude-opus-5-5'` or `provider='ai-gateway'`, `model='bedrock/global.anthropic.claude-opus-5-5'`).
   - `staged/docs_publish.py`: `commit_message()` adds `ai-gateway-bedrock/bedrock/(?:global\.)?anthropic\.(?=claude-)` and maps `claude-opus-5-5` to `'Claude Opus 5.5'` (deduplicating repeated credits across direct Anthropic, gateway Anthropic, and Bedrock routes).
   - `staged/run_lane2.sh`: accepts `ai-gateway-bedrock/bedrock/(global\.)?anthropic\.claude-(opus-5-5|fable-5-2)` as both requested writer model and writer-gate `$FWM` (with `$FWM == */*` requiring an explicit provider), and adds `ai-gateway-bedrock/bedrock/global.anthropic.claude-opus-5-5:max` to `$opus` (`REFUSAL_FALLBACK_CHAIN`). Verified compatible with `/root/.omo/agent/models.json` (`ai-gateway-bedrock` provider, model ID `bedrock/global.anthropic.claude-opus-5-5`) and `/root/.omo/agent/extensions/refusal-fallback.ts` (`parseRung` splits on first `/` and trailing `:<level>`).
   - `staged/fable_gate.sh`: appends `ai-gateway-bedrock/bedrock/global.anthropic.claude-opus-5-5` as the third entry in `WRITERS` after `anthropic/claude-opus-5-5` and `ai-gateway-anthropic/claude-opus-5-5`.

2. Disallowed models remain strictly rejected across every component:
   - Retired `claude-fable-5-1`: removed from `docs_publish.py`'s `WRITERS` map and rejected bare, under `anthropic/`, `ai-gateway-anthropic/`, and `ai-gateway-bedrock/bedrock/...` in `writer_gemini_guard.py`, `docs_publish.py`, `run_lane2.sh`, and `settings-patch.json`.
   - Gemini (all routes: `ai-gateway/gemini/*`, `google/gemini-*`, `ai-gateway-google/*`, bare `gemini-*`): strictly rejected on both `writer` and `prose-writer` lanes in `writer_gemini_guard.py`, `docs_publish.py`, `run_lane2.sh`, and `settings-patch.json`.
   - Aggregators and unapproved providers (`openrouter/*`, `aihubmix/*`, `ai-gateway/aihubmix/*`, `ai-gateway/bedrock/*`, `ai-gateway/openai/*`, `ai-gateway-anthropic-fast/*`, bare `bedrock/*`): strictly rejected in both full-route and split `provider`/`model` forms.
   - Unauthorized Claude models, regions, and regex/suffix bypasses (`claude-haiku-*`, `claude-sonnet-*`, `bedrock/us.anthropic.*`, `bedrock/eu.anthropic.*`, `globalXanthropic.*`, `global.anthropicX*`, `-preview`, `:max`, trailing newlines, `gpt-6x3-astra`): strictly rejected.
   - Non-prose GPT (`openai/gpt-6.3-astra`, `openai/gpt-6.2-sol`, `ai-gateway-responses/openai/*`, bare `gpt-*`): strictly rejected on code-writer (`writer` without `prose-writer`) lanes in `writer_gemini_guard.py` and `run_lane2.sh`, and allowed only on `prose-writer` lanes and tracker prose publishing (`docs_publish.py`).
   - Gate-substitution hardening in `run_lane2.sh`: invalid writer models (for example `anthropic/claude-fable-5-1`, `anthropic/claude-haiku-5-5`, `openrouter/anthropic/claude-opus-5-5`) are blocked from entering the writer-gate substitution block and exit 2 before creating `started.at`.

3. `staged/settings-patch.json` and `PATCH-SETTINGS.md`:
   - Valid JSON containing only the 6 requested `retry.fallbackChains` keys (`anthropic/claude-opus-5-5`, `ai-gateway-anthropic/claude-opus-5-5`, `claude-opus-5-5`, `anthropic/claude-fable-5-2`, `ai-gateway-anthropic/claude-fable-5-2`, `claude-fable-5-2`).
   - Every chain contains strictly Claude Opus 5.5 / Fable 5.2 routes with zero Gemini, OpenAI, Fable 5.1, Haiku, Sonnet, or aggregator entries and zero thinking suffixes.
   - Each staged array matches the corresponding live `aws2:/root/.omo/agent/settings.json` array verbatim with `"ai-gateway-bedrock/bedrock/global.anthropic.claude-opus-5-5"` appended once at the end; repeated 6-key merges are idempotent.
   - `PATCH-SETTINGS.md` explicitly instructs checking that each target array matches the staged prefix before merging, preventing accidental clobbering of workstation `tracker/ops/omo/settings.json` chains that intentionally differ.

## 2. Live-File Diff and Regression Audit

- `aws2:/srv/lanes/writer_gemini_guard.py` and `aws:/srv/qubes-lab/tracker/ops/tools/writer_gemini_guard.py` are identical to each other; `diffs/writer_gemini_guard.py.diff` reproduces `staged/writer_gemini_guard.py` byte-for-byte (`patch --fuzz=0`).
- `aws2:/srv/lanes/run_lane2.sh` and `aws:/srv/qubes-lab/tracker/ops/tools/run_lane2.sh` are identical to each other; `diffs/run_lane2.sh.diff` reproduces `staged/run_lane2.sh` byte-for-byte (`patch --fuzz=0`).
- `aws:/srv/qubes-lab/tracker/ops/tools/docs_publish.py`: `diffs/docs_publish.py.diff` reproduces `staged/docs_publish.py` byte-for-byte (`patch --fuzz=0`).
- `aws:/srv/qubes-lab/tracker/ops/tools/fable_gate.sh`: `diffs/fable_gate.sh.diff` reproduces `staged/fable_gate.sh` byte-for-byte (`patch --fuzz=0`).
- `baseline/settings-patch.json` matches all 6 keys in live `aws2:/root/.omo/agent/settings.json` verbatim; `diffs/settings-patch.json.diff` reproduces `staged/settings-patch.json` byte-for-byte (`patch --fuzz=0`), and `R/MODEL-ROUTING-BEDROCK-20261222/settings-patch.json` symlinks to `staged/settings-patch.json`.
- `MODEL-ROUTING-20261222/out/{test_docs_publish.py,test_docs_publish_parts.py,test_model_routing.py}`: their respective diffs reproduce the staged test files byte-for-byte (`patch --fuzz=0`). Note that `tracker/ops/tools/test_docs_publish.py` differs from `MODEL-ROUTING-20261222/out/test_docs_publish.py` only on line 149 (`user.email=<email>` scrubbed by `ops_sync.py` vs `user.email=<email>`), not a regression from this lane.
- The 5 unchanged helper files copied into `staged/` (`docs_loop.sh`, `lane_exit_watch.sh`, `lane_queue.py`, `remote_lane.sh`, `writer_gemini_guard.sh`) are byte-for-byte identical to `aws:/srv/qubes-lab/tracker/ops/tools/`.
- `diff -rq` confirmed complete parity between `aws:R/MODEL-ROUTING-BEDROCK-20261222/` and `aws2:/srv/lanes/MODEL-ROUTING-BEDROCK-20261222/`.
- Dry-running `staged/writer_gemini_guard.py` against live `/srv/lanes/*/` on `aws2` matched live `/srv/lanes/writer_gemini_guard.py` verbatim (both exited 0 with empty stdout).

## 3. Independent Test Execution

- `bash -n` on all 6 staged `.sh` scripts (`docs_loop.sh`, `fable_gate.sh`, `lane_exit_watch.sh`, `remote_lane.sh`, `run_lane2.sh`, `writer_gemini_guard.sh`): all 6 exited 0.
- `shellcheck` on `staged/run_lane2.sh` and `staged/fable_gate.sh`: identical pre-existing warning counts vs live files (18 lines / 2 SC2086 info notes on `run_lane2.sh`; 26 lines on `fable_gate.sh`), zero new warnings.
- `python3 -B -m pytest -p no:cacheprovider -v test_bedrock_routing.py`: 101 passed in 2.12s.
- `python3 -B -m pytest -p no:cacheprovider -v staged test_bedrock_routing.py` (with tracker `gemini_text_check.py` mounted in a private namespace): 235 passed in 3.94s.
- Original unmodified `MODEL-ROUTING-20261222/out/test_*.py` against `staged/`: 128 passed, 6 failed (solely the 4 pinned two-route refusal-chain cases and 2 retired `claude-fable-5-1` credit cases).
- Independent adversarial test script (0 failures): verified split-field aggregator attacks, regex dot-escape bypasses, newline/suffix bypasses, malformed/missing/stale `.fable.state` handling under `set -u`, Bedrock finder family detection in `*-ver` runs, 3-way `fable_gate.sh` probe ordering and `STICKY=3` hysteresis, and idempotent 6-key merge into live `aws2:/root/.omo/agent/settings.json`.

## 4. Provenance Check

- Author lane `MODEL-ROUTING-BEDROCK-20261222` (`aws2:/srv/lanes/MODEL-ROUTING-BEDROCK-20261222/out.jsonl`, 19,712 lines, exit code 0): all 61 assistant `message_end` events ran on `provider=openai`, `model=gpt-6.3-astra` (60 `toolUse`, 1 `stop`, 0 fallback turns, 0 errors).
- Reviewer lane `MODEL-ROUTING-BEDROCK-REV-20261222` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`): all assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (Google Gemini family, independent of OpenAI).

## 5. Non-Blocking Follow-Up Notes

- Reverse availability chain: `settings-patch.json` matches the 6 keys requested in the brief. If `fable_gate.sh` starts a lane directly on `ai-gateway-bedrock/bedrock/global.anthropic.claude-opus-5-5` and Bedrock has a transient mid-run error, adding a 7th key `"ai-gateway-bedrock/bedrock/global.anthropic.claude-opus-5-5": ["anthropic/claude-opus-5-5", "ai-gateway-anthropic/claude-opus-5-5"]` in a follow-up would allow mid-run availability fallback back to Anthropic.
- `prose_writer.py` (outside this task's scope) still hardcodes the two-route Opus chain without Bedrock; update separately if clean-context `prose_writer.py` should also fail over to Bedrock.

Written with AI assistance: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) inspected all staged files, live-file diffs, test runs, adversarial cases, and transcript provenance without modifying live or staged files.
