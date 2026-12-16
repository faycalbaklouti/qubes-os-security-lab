# Rule change after the brief (for the critic)

This lane started at 2026-12-15T23:40Z. At 23:51Z the user's 15 Dec choice was written into both AGENTS.md files and into qubes-description-quality:

- AGENTS.md (rule 6a, both copies): "Every PR description carries its decisive test traces (user rule, 2026-12-12; since 15 Dec the user chose \"Decisive lines only\": the folds quote only the few lines that prove the before and after results, and the full commands, logs and outputs stay on the proof page, linked)".
- qubes-description-quality D2.1 item 5: "one collapsed <details><summary>...</summary> per run (before, after, regression, unit or CI) quoting only the decisive lines, the command and the few output lines that show the result, with the full commands and logs on the proof page (D2.6; the user, 15 Dec: \"Decisive lines only\")."
- D2.1 item 6: the one-sentence disclosure plus the per-step model list on the proof page is the new form; "the older `Models used:` line before `Written with AI assistance.` stays accepted on items written before". This PR was opened on 13 Dec, and the published proof page has no model list yet.

So the brief's "keep the existing plain trace folds below it unchanged" is superseded for the folds (D2.9: regenerate after a rule change). The brief's other limits stand: description only, title unchanged, no separate comment.
