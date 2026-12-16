# PREJUDGE-20261216-0303-1: summary

Judge model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from `PI_PROVIDER`/`PI_MODEL`), the only model in this session. I wrote none of the code or text I judged, and I changed no item, body, bundle or other lane's file.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-mgmt-salt-PR-50 (QubesOS/qubes-mgmt-salt#50, pr-revision) | post | No review or comment is outstanding. Tree `2875bb75`, the commit message and the body match what the shape round (GPT 6.3 Astra: ship) and the cut-only prose round (clean) approved. Fable 5.2 wrote every code edit and Claude wrote the text; no Gemini span touched a submitted file. | pr-body: 0 failures, 1 warning; commit-msg: 0 failures, 0 warnings; shape: 0 failures, 0 warnings (27 changed non-test lines) |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-mgmt-salt-PR-50.json` (body sha256 `23ad91e028e189521546093b81cd522e5923289071b7b66ddb120d808017519d`, tree `2875bb75a1282568a1adaedbe63baedab71cf04f`, PR head seen `81774bc7`, no activity by anyone else, checked 2026-12-16T03:12:55Z). The checker outputs are saved in this folder (`style-body.txt`, `style-commit-msg.txt`, `style-shape.txt`).

## Warning

- `lead` (body): the first sentence names `qvm-backup-restore --paranoid-mode` and `disp-mgmt-<target>`. They are the precondition and the name the attacker gives their qube, not a file, function or variable. This is kept.

## Notes for the orchestrator (not blocking)

- After the reader test, the lane deleted the Ctrl-C paragraph whole, including two sentences the reader didn't quote, which only referred to the deleted ones. The testing fold still says "the ignored error", which the visible text no longer mentions. The commit message on this one-commit PR explains it, so it doesn't block.
- `RESUBMIT-ATTRIB/attribution.json` still describes the PR's old commit (patch by Opus 5.5). The proof page's table covers the new code (Fable 5.2), which I checked against the code lane's transcripts. The attribution file should be refreshed after the push.
- lanes4 doesn't resolve from aws2. Every lane behind this item (RESUBMIT-CODE-mgmt-salt attempts 1-5, RESUBMIT-V3-mgmt-salt, the prose-writer session) has its transcript on aws2, and I read them all.

## Models used in this lane

| Step | Model |
|---|---|
| All checks, transcript reads, verdict, this summary | Claude Opus 5.5 |
