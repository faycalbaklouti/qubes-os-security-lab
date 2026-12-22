Bedrock is the third writer probe and the last availability fallback in all six requested chains. I staged the scripts and settings without changing live routing.

The runner rejects unapproved writers before the gate can switch them to another route. The guard checks both complete routes and transcripts with separate provider and model fields. Only prose jobs may use the two approved GPT alternatives.

## Files

The runner changes are in `staged/run_lane2.sh` and `staged/writer_gemini_guard.py`. The ledger changes are in `staged/fable_gate.sh` and `staged/docs_publish.py`. The other scripts are unchanged test dependencies.

See [PATCH-SETTINGS.md](PATCH-SETTINGS.md) for the six-key merge. The settings diff uses `baseline/settings-patch.json`, not a full configuration. All eight unified diffs in `diffs/` reproduced their staged files byte for byte with no fuzz. I checked the uploaded files by SHA-256.

## Tests

All 235 staged tests passed on Python 3.12.3. All six shell scripts passed `bash -n`.

| Scripts | Tests | Passed | Failed |
| --- | --- | ---: | ---: |
| Original | Original | 134 | 0 |
| Original | New | 57 | 44 |
| Staged | Original, unchanged | 128 | 6 |
| Staged | Updated previous suite | 134 | 0 |
| Staged | New | 101 | 0 |

Four original cases required exactly two routes and two required credits for the retired writer. The staged tests check the exact expanded chain, reject the retired credit and still verify numeric page order with three approved authors. The original suite remains untouched in the previous lane.

Run from the lane directory:

```sh
python3 -B -m pytest -p no:cacheprovider -q test_bedrock_routing.py
for f in staged/*.sh; do bash -n "$f" || exit 1; done
python3 -B -m pytest -p no:cacheprovider -q staged test_bedrock_routing.py
```

The last command needs the ledger's `gemini_text_check.py` at import time. I used the tracker's copy in a private mount namespace. SSH, SCP, probes and RPC used local substitutes. I didn't test provider availability or install anything.

ShellCheck reported the same six notes on both versions of the two routing scripts: four word-splitting notes and two alphabet-range notes. The Python and test-quality checks passed for the new suite. I fixed the style check's semicolon warnings in both notes. Independent review remains pending before installation.

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, programming, omo-relay, bun 2026-12-22 15:11:13 UTC

The style checker flags the model list for public issues. This internal lane report requires it for the handoff.

Models used: GPT 6.3 Astra (source analysis, internal scripts, settings, tests, verification, self-review and text). No model switch recorded.

Written with AI assistance: GPT 6.3 Astra staged and tested the routing changes without manual review.
