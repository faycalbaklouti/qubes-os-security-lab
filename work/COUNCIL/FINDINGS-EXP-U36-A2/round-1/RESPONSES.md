# FINDINGS-EXP-U36-A2 round 1 (plan): answers

Critic: GPT 6.3 Astra (the only critic that answered). Author: Claude Opus 5.5.

## Blocking

1. Substitution map discloses the removed identifiers. Accepted in part. The READMEs won't print the map. Each says only: "The logs use short names for the test qubes, features and files, and leave out private host names and paths. Nothing else in them was changed." The map stays in the lane notes (internal). The leak scan now also covers file names, link targets, the prose of every page, and credential patterns (tokens, private keys, passwords).
   Rejected in part: the audit page file name `docs/audits/exp-u36-2026-12-14.md`. The orchestrator's brief prescribes this exact path. It is the tracker's established convention: 25 pages in `docs/audits/` at base 9f3c4103 use `exp-uNN-<date>.md`. The documentation lanes link pages by that pattern. The ID names an audit, not a host, lab or person.

2. Security conclusion rests on labels. Accepted. Each proof README gets a short paragraph with the reason from the observed effect: who can cause it, what it changes, and whether anything crosses a qube boundary. The audit page gets a per-finding reason list. Finding 1 cites ben-grande's review on qubes-core-admin#1041 and the issue text of qubes-issues#11418: only dom0 can change the template, and the qube gets the same policy decisions at its next start. The wording is "the tests showed no security impact", never "is not a security issue because it is tagged bug".

3. Evidence check. Accepted. Before the prose round, a fact sheet (FACTS.md) maps every claim on every page to its log file, line, command and return code. It labels causes either as source lines (with the matching revision) or as inferences. It records the installed build (qubes-core-dom0 4.4.1-1.96, whose files match main e4f81ba1) separately from the revision of the permalinks (fb2b66d8). The two differ only in an unrelated qubesvm.py fix, 54618967, outside the lines cited. The classification history of finding 1 is checked against the posted review and comments of #1041 and #11418 in the GitHub snapshot (taken 11:37 UTC 16 Dec).

4. Model disclosure. Accepted. Each new README ends with a table "Models used for each step". The rows are finding, verification, page text and page review, taken from the transcripts (first run: Claude Fable 5.2 348, Gemini 4 Neon 102, Gemini 4 Carbon 153 assistant messages; verification: Gemini 4 Neon 141, Gemini 4 Carbon 39, GPT 6.3 Astra 168) and the council record. Each table says that nothing was checked by hand. The disclosure sentence stays last.

## Non-blocking

1. Lead with a symptom. Accepted: the audit page opens with the worst observed effect (a disposable started at the wrong moment leaves qubes.xml in a state that stops qubesd from starting), then the build.
2. Who changed finding 1's tag. Accepted: "The tag finding is `bug:low` since ben-grande's review of qubes-core-admin#1041", with links to the PR, the issue and the existing proof. The existing proof README already says "The early tag update isn't a security issue: only the administrator can change the template", so it stays unchanged.
3. Authority instead of observation. Accepted: pages say what the second run showed ("the second run refuted ...", "the second run did not repeat ..."). Finding 6 separates the two effects the second run reproduced from the two first-run observations it did not, and the sanitizer runs from the live runs.
4. "Checked and found clean". Accepted: the section is "Checks that passed". Each row names the behaviour checked, and an untested-cases list sits next to it.
5. Table width. Accepted as a check, not as a change: the page keeps the five columns of the sibling pages and is rendered on desktop and phone in light and dark. It gets fewer columns if the phone render wraps badly.
6. Scripts left out. Accepted: for each README I check that the logs show the setup and the commands, and say where each command ran (dom0 lines start with `$`, in-qube lines with `IN <qube> $`). Where a setup step is not printed, the README says so. For example, the policy file that allowed qubes.Log in the second run appears in the logs only when it is removed.
7. Links for precedent. Accepted in PLAN.md: the sibling pages at base 9f3c4103.
