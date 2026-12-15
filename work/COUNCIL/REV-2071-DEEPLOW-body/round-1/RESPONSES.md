# Body round 1 responses (prose), REV-2071-DEEPLOW-body

Author: Claude Opus 5.5 (direct route, then the ai-gateway route of the same model after a provider error at about 23:05 UTC). Critics: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (3 blocking); Gemini 4 Carbon failed. Body v2 answers every point; style-check --kind pr-body: 0 failures, 2 warnings (the template's "## Checklist" heading and "This change accounts for:").

## Blocking

1. Astra: folds were excerpts. Fixed. The live folds now show each command before its output (rpm install with its filter, rpm -q and sha256sum, key generation, the dom0 key hash, and every check in vault with its qvm-run line and script name). The unit-test fold is the unfiltered `pytest -v --tb=short` output of three runs. `make lint` is complete. `make test-local` shows its command, header, the six tests of this file and the summary, and states that 553 lines are omitted and where the full log is (PROOF-RULES 5a: "keep the complete relevant sections and say where the rest is"; the full output is 55 KB).
2. Astra: rpm --nodeps caveat. Fixed in the spoiler.
3. Neon: "finding by unknown". Rejected. #2070 isn't a user report: it was filed by our account (tracker docs/submissions.md), found by an AI session whose model the attribution record doesn't name (RESUBMIT-ATTRIB/attribution.json gives "finding by unknown" for #2070 and #2071). The user's rule asks to disclose every step; dropping it would hide that the finding was AI-made. style-check accepts the line.
4. Neon: internal labels, our stale SHA, PR history in folds. Fixed. No "ARM" labels, no SHA of our branch (it changes when the commit is signed), and no comparison with the earlier head (that stays in the proof README). Runs are labeled "this branch", "this branch with the script from its base (b7f8edbd553f)" and "current main (c114b6593600)".
5. Neon: mangled pytest output and summarized make runs. Fixed (as 1).

## Non-blocking

- Opening sentence (both): fixed. "The USB export of the public key refuses any folder whose path has a space, such as a drive labeled "USB DISK"."
- Prefix wording, "It now runs" (both): fixed. "On `main`, the prefix check runs on the `shlex.quote()` output, which starts with a quote for such a path. The check now runs on the unquoted path, and the shell commands still get the quoted one."
- Paragraph 2 tense, passives, where CL is (both): fixed, present tense for main's behaviour, "another folder in the vault qube"; the exact CLÉ result is only in the spoiler (Astra).
- "Control characters are refused too" (Astra): fixed ("Refusing control characters also keeps them out of the dom0 terminal.").
- Why ASCII instead of UTF-8, citing #2025 (Neon): rejected. It would predict the maintainers' plans ("may" in deeplow's comment); the maintainer asked for the rule, and round 1 of the plan council asked to omit such predictions.
- Unmount sentence (Astra): kept.
- Table to three rows plus a regression sentence (Astra): done. ESC row as a full path with \033 notation (Neon): done.
- Setup sentences and the two bases (both): split; base b7f8edbd553f for the live runs and current main c114b6593600 for the unit run are named.
- Screenshots in the spoiler (Astra): not embedded. Their permalinks exist only after the publisher pushes the proof folder; the spoiler points to them through PROOF_URL.
- Checklist note (both): fixed without a reference to the thread: "USB drive names must now be printable ASCII for this export". The two template WARNs stay (repository template).
- "original finding model unknown" (Astra): rejected, see blocking 3; the attribution record's wording is kept.
- PROOF_URL (Neon): the publisher replaces it (TEXT-NOTES.md).
