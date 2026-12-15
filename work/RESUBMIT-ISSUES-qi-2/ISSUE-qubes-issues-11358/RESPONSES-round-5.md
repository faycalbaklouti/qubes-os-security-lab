# Responses to council round 5, RESUBMIT-ISSUES-qi-2-11358

Result of the round: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; 0 blocking points). All three critics are already named in the review list. The round-5 body is final before publication (sha256 f3ee543e6aec0b83..., identical to the round-5 input). After proof_step.py replaces PROOF_URL and PROOF_BASE, the judge runs one more round on the substituted body (plan decision 8), as all three critics also ask.

Plan decision 12 allows changes after a clean round only for factual errors, wrong or missing links and the model line. None of the points below is one of those, so the body stays.

## GPT 6.3 Astra

- Move "From the code, I expect the next paranoid restore to clear it." to Additional information: kept. The sentence qualifies the one before it ("The restore copies the tag"), and moving it would leave that sentence unqualified in the summary.
- "Qubes OS 4.3.2" instead of "R4.3": kept. The issue template and the issues norms use `R4.3`; the packages name the exact build.
- Tag step, grounds, fold, passives, model line: kept, as recommended.
- Publication hold and a check of the substituted body: already plan decision 8 and the queue item notes.

## Gemini 4 Neon

- "paranoid restore" before paranoid mode is introduced, and the source of "From the code": kept. The first sentence of the summary names the restore of an untrusted backup, and the linked restore code is where the tag is copied; the clearing path is named in FACTS.md.
- Past tense of the backup-location sentence, space inside a placeholder: kept; no factual error.
- Unresolved tokens: held for the publisher (plan decision 8).
- Checker WARN S6 on the model line: recorded, as on every body.

## Gemini 4 Carbon

- "must not exist when the restore starts, so that the restored qube gets its name": kept. Without `--rename-conflicting` an existing qube of that name is skipped, and with it the restored qube gets another name, so in both cases the qube must not exist for the restore to give it that name.
- Tense shift and the role-name note inside the fold: kept, as above; the visible block shows role names only, and the fold says what was renamed.
- Title, release, grounds, steps, fold and trailer: confirmed; kept.
