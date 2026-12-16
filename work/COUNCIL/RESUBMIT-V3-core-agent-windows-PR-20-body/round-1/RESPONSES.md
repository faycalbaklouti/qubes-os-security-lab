# RESPONSES: RESUBMIT-V3-core-agent-windows-PR-20-body, round 1 (plan)

Author: Claude Opus 5.5 (claude-opus-5-5). Critic: GPT 6.3 Astra. Its choice: option 2, the same as the plan.

## Blocking

1. One fold for two runs, no normal-use trace. **Accepted.** The body gets three plain folds after the bold Testing and verification fold. They hold the before run (stock), the after run (this head) and normal use (the https request on this head with the Edge window). Each has the recorded request and its decisive output lines. The proof page records no CI run and no build output beyond the EWDK build itself, so there is no build or CI fold. The Testing fold names the build as a fact. FACTS.md now has the three folds.
2. The proof page has to carry the per-step models. **Accepted, with this mechanism.** When the publisher puts a proof page out, the pipeline's `models_step.py` writes the per-step model list onto it from the item's `models` record. The proof links in the texts then point at that new commit. That is how gui-agent-windows#15 went out on 16 Dec (tracker `238befc8`). The orchestrator's note for this lane says "Don't publish model lists", so I don't edit the tracker page myself. The item gets a complete `models` record with one key per step, and the body says PROOF_URL where the link goes, so the publisher can replace it with the page that has the list. The disclosure sentence says that no step was checked by hand. That is true: the records show AI work for the finding, patch, text, build and tests, and omeg's review of the code is the only human step.
3. Restoring a fact after the cut would ship unreviewed text. **Accepted.** The prose round judges the body exactly as it would be posted: the title (as an artifact), the screenshots, the links and the disclosure sentence. If the cut text needs any change other than taking it, round 2 runs again on that exact text. A block in round 3 holds the item.

## Non-blocking

- Keep the commit, title and tag, and push or reply nothing: **accepted** (plan unchanged). Before queueing, the live head, body and title are checked against the GitHub snapshot (`taken_at` 16 Dec 09:29 UTC).
- Security grounds naming the permission and its limits: **accepted.** FACTS.md says the caller is a qube that the policy lets call `qubes.OpenURL` on the Windows qube. That permission is meant to open a URL, and the shown effect is starting a local program. The default policy asks the user.
- "URLs with literal spaces or non-ASCII are refused": **accepted**, now "URLs that contain a space or a non-ASCII byte are refused". The 4096-byte limit stays in the change, and the scheme check is described as a prefix check, not as full URL validation.
- Screenshot attribution: **accepted.** The process trace shows Calculator from the NUL-terminated calc.exe requests and cmd.exe from the NUL-terminated cmd.exe request. The caption says "two Calculator windows and a cmd.exe window, started by the requests that end in a NUL byte", which is what the proof page says the screenshot shows.
- `release4.3`: already dropped (not on the proof page).
- The "costs him nothing" rationale: **accepted**, replaced with "The approved code stays unchanged".
- Council archive and D1.2 placement: kept as planned (MOVED.md; every fact in FACTS.md carries V/T/F/X). The final style check runs with `--repo` and the unchanged title, and every WARN gets an answer.

## Plan after round 1

Unchanged choice (option 2), with these changes: three plain trace folds (before, after, normal use), the title and the disclosure in the prose round, and PROOF_URL in the body for the publisher. No second plan round: no critic point changes the option, and the changes above are in FACTS.md, which the writer and the prose round both see.
