# RESUBMIT-PROSE-doc-1788, round 2 (prose): answers

Author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc, 14 Dec 2026 22:05 UTC. Critics: GPT 6.3 Astra (blocks, 1 point), Gemini 4 Neon (ready after the non-blocking changes), Claude Opus 5.5 (ready after the non-blocking changes). Result of the round: blocking, 1 blocking point. Every point is answered below. The changed text is `PR-1788/body.md`, which goes to round 3. The text this round judged is kept as `round-2/inputs/body.md`.

A first run of this round was stopped with one critique. Its answers are in `round-2.first-attempt-one-critique/RESPONSES.md`.

Size of the visible text: 330 words in the round-2 artifact, 336 after these changes (checker count, trailer lines included).

## GPT 6.3 Astra

| Point | Answer |
|---|---|
| B1: "Step 8 exited with status 2 ..." and the fold summary give the status of the pipeline to the whole step. The changed step has three commands, and `$?` after the last one (`rm`) is 0 | Accepted. The status is the pipeline's wherever the text gives one: "the step 8 pipeline prints errors, but it writes the complete image and exits with status 0" (sentence 2), "The step 8 pipeline exited with status 2 in all 40 of its runs." (paragraph 4), and the summaries of folds 2, 3 and 4. Fold 3 has the proposed summary: "With this change: the step 8 pipeline exits with status 2 and extracts no modified data". The recorded output is unchanged. The remark also concerns the page: after the change a reader who looks at `$?` at the end of step 8 sees the status of `rm`. That is in the lane summary for the code lane. This text doesn't claim anything about it. |
| N1: setup and observation in one sentence | Accepted, in two sentences, with a verb that says what was tested: "I tested the commands from the page on backups made by Qubes OS 4.3.2, flipping one bit per run. They extracted modified data in 53 of 56 runs." |
| N2: the scope sentence could say why, and "as `qvm-backup-restore` does" can then go | Accepted: "So the integrity protection of Qubes 4 backups doesn't hold for the emergency procedure on this page. `qvm-backup-restore` already verifies each part before extracting it." The clause in paragraph 3 is removed. The first of the two sentences is the one Claude Opus 5.5 proposed. |
| N3: keep the attacker subject | Kept. |
| N4: `/tmp` is where the tests had the file, not a requirement of the commands | Accepted, with the proposed sentence: "Each step needs temporary space for one decrypted part (up to 100 MiB in these tests)." |
| N5 to N7: keep the title, the tag, the symptom first, the one excerpt, plain program names, no heading, the release, the container, the GNU tar limit, the folds, the r4.3 evidence and the model line; correct the tracker's attribution separately | Kept. The tracker follow-up is in the lane summary. |

## Claude Opus 5.5

| Point | Answer |
|---|---|
| "That defeats the integrity protection" says more than happens: scrypt detects the change, and the commands of the page ignore it | Accepted, with the proposed sentence: "So the integrity protection of Qubes 4 backups doesn't hold for the emergency procedure on this page." |
| "keeps the complete image" | Accepted: "writes the complete image". |
| "I tested this ..." has no antecedent | Accepted, see GPT N1. |
| The text never says that the status after a failed part comes from tar | Accepted: "That status comes from tar, and I tested only GNU tar." |
| Optional: add that 29 of the 53 runs also exited with status 0 | Not added. Sentence 2 and its five lines show that case, and a critic of round 1 blocked on the number of counts in the text. The numbers are in the folds. |
| The block shows `vm20/`, the page `vm123/` | No change, as proposed. The first fold explains it. |
| The proof page's model line | Tracker follow-up in the lane summary. The permalink in the body can't show a corrected page unless the page is published again first, which this lane can't do. |
| Harness lines in the folds | Left, as proposed: the folds are the published logs line for line. |
| Length; the facts checked | Noted. Nothing was added beyond the rewrites the critics asked for. |

## Gemini 4 Neon

| Point | Answer |
|---|---|
| "I tested this ..." skips the sentence before it | Accepted, see GPT N1: the sentence names the commands from the page. |
| The attacker subject is long and has "can" twice; a conditional clause is the other form the bulletins use | Kept as it is. GPT 6.3 Astra and Claude Opus 5.5 both asked in this round to keep the form of QSB-122, with what the attacker controls in the subject. |
| "changed commands" and "changed data" in one sentence | Accepted. The patch is "the new commands" or "this change", and data altered through the backup is "modified data" everywhere. |
| "restore" in the present tense in the verification paragraph | Accepted: "restored". |
| The r4.3 fold has no log in the proof folder; drop it or publish the check there | Kept. GPT 6.3 Astra asked in this round to keep the r4.3 evidence, and the critics of the sister item blocked on the r4.3 sentence while nothing on the page backed it. The lane summary proposes adding the check to the proof folder with the model-line correction. |
| Confirm the reviewer list after the round | Done: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 answered in rounds 1 and 2. It is checked again after the last round. |

## Checker on the changed text

`style-check --kind pr-body --repo QubesOS/qubes-doc --title "Emergency restore v4: extract only verified parts [sec:low]" --all-linguistics`: 0 failures, 1 low-level prompt (the length of the subject "An attacker who can modify the backup file in storage or in transit", kept for the reason above). 56,958 characters.
