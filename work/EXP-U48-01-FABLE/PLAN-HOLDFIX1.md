# PLAN: hold fix 1 for EXP-U48-01-FABLE (model disclosure)

Writer: Claude Opus 5.5 (this session, PI_MODEL claude-opus-5-5). Date: 17 Dec 2026.

## The hold (pre-judge, 17 Dec 22:19 UTC, verbatim)

"The model disclosure is not true as written. The PR sentence says "Claude Opus 5.5 found the bug" and the proof page says "finding by Claude Opus 5.5". But the bug was first found and published on 12 Dec by lanes EXP-U3 and EXP-U3-ver (tracker proof fwupd__fwupd__contrib-qubes-jcat-unsigned, model not recorded), which EXP-U48 read at its start. EXP-U48's own work on it also has Gemini 4 Neon and Gemini 4 Carbon turns."

## Evidence gathered (assistant messages only, `message_end` events)

| Source | What it shows |
|---|---|
| aws `EXP-U3/SUMMARY.md`, `findings.json`, tracker proof `fwupd__fwupd__contrib-qubes-jcat-unsigned` (tracker commit 4754696e7, 12 Dec 17:21 UTC) | First finding of the bug (finding-02, "3 bypass variants ACCEPTED by upstream code"). No model named anywhere; no EXP-U3 transcript on aws2. |
| aws2 `/srv/lanes/EXP-U48/attempt-1/out.jsonl` | Claude Opus 5.5 15 tool turns, Gemini 4 Neon 28, Gemini 4 Carbon 11 (both read contrib/qubes and patch 0011; Neon made the throwaway UpdateVM on a lab dom0; Carbon prepared the UpdateVM-to-dom0 test); Kimi K3.1 13 turns and Claude Fable 5.2 1 turn, all errors with no output. |
| aws2 `/srv/lanes/EXP-U48/out.jsonl` | Claude Opus 5.5 208 tool turns (44 on fwupd, the live reproduction); Gemini 4 Neon 22 (wrote the EXP-U48-01 findings.json entry and the lane summary). |
| aws2 `/srv/lanes/EXP-U48-ver/out.jsonl` | Gemini 4 Neon only (18 assistant turns). |

## Options

1. Keep "Claude Opus 5.5 found the bug". Rejected: untrue, the hold reason.
2. Name the earlier lane by its internal ID in the PR. Rejected: internal IDs don't go in public texts (communication rule 5).
3. Chosen (amended after round 1): keep each role apart. The PR sentence carries attribution only: an earlier run of our audit found the bug first without recording its model, Gemini 4 Neon and Gemini 4 Carbon prepared the reproduction, Claude Opus 5.5 reproduced it and wrote the patch, tests and text, Gemini 4 Neon verified it, GPT 6.3 Astra reviewed plan, patch, final tree and text, nothing checked by hand. Date and lab details stay on the proof page and in the testing fold. The proof page's `Models used:` line lists every step, the correction and its reviewer included. Errored-only turns (Kimi K3.1, Claude Fable 5.2) did no part of any step: internal record only.

Maintainer preference: neither fwupd's CONTRIBUTING.md nor its PR template prescribes disclosure wording; SECURITY.md asks AI-found bugs to come with a PR and unit tests. Our own rule (one sentence, every model that did part of a step) decides.

## Changes (texts only; code, tree 86a283b0 and bundle untouched)

- `PR/body.md`: the last sentence is rewritten as above; the filled proof permalink goes back to `PROOF_URL` so the publisher republishes the corrected proof page and fills the new permalink.
- `proof-for-publish/fwupd__fwupd__qubes-metadata-pkcs7/README.md`: the `Models used:` line names the same steps.
- `PR/title.txt`: unchanged, judged again in the prose round.
- Item `models`: one key per step, with the first finding, the reproduction and the hold fix and its review added.

## Review

Council item EXP-U48-01-FABLE-HOLDFIX1: round 1 `--kind plan` on this file, round 2 `--kind prose` on the title, body and proof README, by a model of another family (GPT 6.3 Astra as council.py picks it). Then style-check on body (pr-body) and README (issue).
