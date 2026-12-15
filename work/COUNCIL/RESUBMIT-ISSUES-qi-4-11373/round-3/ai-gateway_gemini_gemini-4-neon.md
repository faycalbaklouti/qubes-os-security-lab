BLOCKING: none

NON-BLOCKING:
- In the fold footer, `[This folder](PROOF_URL) holds the log, the step file and the script that ran it.` leaves the trailing pronoun `it` ambiguous between the step file and the run from the fold summary (D0 W7), and opens with an unintroduced demonstrative `This folder` (W7). | Name the steps explicitly instead of ending with a bare pronoun, and identify the linked directory as the run or proof folder in plain words rather than using an unintroduced demonstrative.
- In step 2, `Then make the time service in \`clock\` hang, and make \`clock\` the clock qube:` repeats the same causative verb twice in one short instruction, whereas the cleanup line below uses `set` for changing the preference (W1/T5 phrasing consistency). | Use a verb matching the cleanup line for assigning the clock-qube preference so step 2 avoids repeating the first verb.

CHOICE: Option B from `PLAN.md` (short pointer issue with the six template headings plus one collapsed fold holding the 15 Dec run log). With `QubesOS/qubes-core-admin#1016` and `QubesOS/qubes-core-admin-linux#253` open, keeping the visible body short and copy-pasteable matches ben's 12 Dec steer (`AGENTS.md` 7d) and the short structure of fast-fixed human issues (`ISSUES.md` s. 4), while the single fold satisfies `qubes-description-quality` D3.7 and `AGENTS.md` 6a for an issue claiming a live result without adding lab identifiers or cluttering the visible text (unlike Option C, which kept lab qube names and non-reproducible inspection steps, and Option A, which omits the folded trace).

VERDICT: ready
