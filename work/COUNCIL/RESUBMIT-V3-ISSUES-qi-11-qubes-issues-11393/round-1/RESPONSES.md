# Responses, round 1 (plan), qubes-issues#11393

BLOCKING
1. Proof page lacks model attribution. Rejected. The brief for this lane says the pipeline writes the 'Models used for each step' table into the proof page from the queue item's `models` field before the pre-judge, and points the body's proof links at that commit; lanes must not write it themselves. The item carries the full per-step record.
2. `(empty)` was not printed. Accepted. The fold quotes the lines as printed; Actual says in words that the archive directory was empty.

NON-BLOCKING
- Title, kind, in place: accepted. No comments on the issue (snapshot), nothing quoted.
- Release line without the main revision; starting conditions (Fedora 44 app qube, `/tmp` a tmpfs): accepted.
- Summary subject: accepted, the summary starts with what the tool does.
- Actual and one fold: accepted.
- "Nothing is lost" -> "the original stays next to the trusted copy"; `--in-place` named with "which replaces the original": accepted (proof table R2: "original removed").
- Cause and PR links only: accepted.
- Disclosure: Accepted in substance: the disclosure is one sentence without a semicolon.
- "Human minor reports" overstated: accepted; the plan now cites human bug reports and #11298.
