# MODEL-ROUTING-REV-20261222 Summary

VERDICT: accept

Independent second-family review of `R/MODEL-ROUTING-20261222/` (internal model-routing updates retiring `claude-fable-5-1`, holding `*claude*` lanes on Anthropic outages, and adding `prose-writer` fallback to GPT 6.3 Astra / GPT 6.2 Sol while keeping code writers Claude-only and Gemini strictly forbidden on both).

## Checks Completed

- **Provenance:** Verified `/srv/lanes/MODEL-ROUTING-20261222/out.jsonl` ran 86/86 assistant `message_end` turns on `openai/gpt-6.3-astra` (0 fallback turns). This review ran 100% on `ai-gateway/gemini/gemini-4-neon`. Verified `aws` and `aws2` copies of `src/`, `out/`, `PATCH.diff`, `test-output.txt`, and `SUMMARY.md` are identical.
- **Patch integrity:** `patch -p1 --forward -i PATCH.diff` on a scratch copy of `src/` matched `out/` byte-for-byte (`diff -ruN` exit 0).
- **Policy and security invariants:** Verified every check in `REVIEW.md` (zero active `claude-fable-5-1` probing/fallbacks; Gemini blocked on both `writer` and `prose-writer` across `run_lane2.sh`, `writer_gemini_guard.py`, `docs_publish.py`, and `gemini_text_check.py`; code writers strictly Claude-only; `prose-writer` touches both `writer` and `prose-writer` for `prejudge_launcher.py` compatibility; `lane_exit_watch.sh` and `lane_queue.py` hold `*claude*` including non-writer verifiers on fresh `down` without holding OpenAI/Gemini; `docs_publish.py` regex and `style-check` commit-message check pass; `/root/.omo/binary-runtime/5.1.160/omo` exists and is executable on `aws2`).
- **Independent test execution (on `qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`):**
  - `bash -n` on all 6 `.sh` files: 6/6 passed.
  - `shellcheck` diff vs `src/`: 0 new warnings (2 pre-existing warnings fixed).
  - `pytest` (`test_docs_publish.py`, `test_docs_publish_parts.py`, `test_model_routing.py`) in an `unshare -m` private mount namespace with tracker `gemini_text_check.py`: **134 passed in 1.63s**.
  - Adversarial sandbox checks: 56 `run_lane2.sh` `set -u` / malformed `.fable.state` combinations, `FOO-ver` google-finder + `FST=down`, `fable_gate.sh` both-down transition, `writer_gemini_guard.py` empty/missing model fail-closed check (plus scan of 120 real recent `out.jsonl` files confirming 0 empty non-error assistant models), and `lane_queue.py` env isolation.
- **Non-blocking notes recorded in `REVIEW.md`:** `FABLE_RESUME_CAP` in `lane_exit_watch.sh` still matches `*fable*` rather than `*claude*`; `run_lane2.sh` line 87 / `writer_gemini_guard.py` line 10 use basename `claude-*` matching; `lane_queue.py` pops `PROSE_WRITER_LANE` but not `WRITER_LANE`; pre-existing `lanes4` remains in `fable_gate.sh`, `lane_exit_watch.sh`, and `lane_queue.py`.

## Files Written

- `REVIEW.md` (local and `R/MODEL-ROUTING-REV-20261222/REVIEW.md`)
- `SUMMARY.md` (local and `R/MODEL-ROUTING-REV-20261222/SUMMARY.md`)
- `STATUS` (local and `R/MODEL-ROUTING-REV-20261222/STATUS`)

No live files were installed or modified, and no replacement patch was emitted.

Models used: provenance check, code/invariant review, independent test execution, and review notes by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`).
