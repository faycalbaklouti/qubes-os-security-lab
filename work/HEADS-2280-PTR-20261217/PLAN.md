# PLAN: HEADS-2280-PTR-20261217, pointer edit of linuxboot/heads#2280

Problem: our open issue linuxboot/heads#2280 still offers only our two anonymous RFC patches as the fix. Since 15 Dec the Heads maintainer has his own fix in draft PR #2295 ("Fixes #2280"), and the body doesn't say so.

Constraint (brief): add one factual line and keep every other byte of the live body as posted. Full rewrites of this body hit provider refusals before, and the issue has no comments, so nothing quoted is touched.

## Options

Where the line goes:
- A1. First paragraph under `### Patches (anonymous RFC)`. It's the first thing a reader of the fix section sees, and it doesn't split the patch list from its intro or from "Regression checks".
- A2. After the patch list, before "Regression checks:". That paragraph would then read as if it tested #2295, which we didn't build or test.
- A3. Last visible paragraph, before the folds. It comes after the limitations and is easy to miss.
- A4. In the lead. Most visible, but the lead says what breaks, and the brief keeps it as it is.

Wording:
- B1. `Draft PR #2295 is the Heads maintainer's fix for this issue.` One plain sentence that says who, what and its state.
- B2. "...maintainer's own fix...": `own` reads as a contrast with our patches and adds nothing.
- B3. Without "Draft": stays true after the PR leaves draft, but drops the one status fact a reader needs today (not merged), which the brief asks for. When #2295 merges, its "Fixes #2280" closes the issue, so the word only goes stale on a closed issue.
- B4. "@tlaurion opened draft PR #2295": names the person where the role is what matters, and an @mention can ping him about an edit he doesn't need to read.
- B5. Adding "(not tested here)": the table already labels the tested ROM "Patched ROM (`01` + `02`)", and the clause raises a question the issue doesn't need to answer.

## Maintainers' preference (evidence)

- qubes-description-quality D3.1: when a fix PR exists, the PR carries the explanation and the issue stays a pointer to it.
- tlaurion's PR links the issue with "Fixes #2280" and keeps the explanation in the PR, so the issue needs only the pointer.
- Heads has no recorded preference on issue edits (no guide in the qubes-code-quality references, and the README names no process), so the smallest edit that informs readers wins.

## Choice

A1 + B1. Checks: style-check before and after (no new finding), and one council round (`--kind issue`, GPT 6.3 Astra) on body.md, with FACTS.md and edit.diff as context.

Decided after council round 1 (clean): its one cut, " for this issue", is accepted, so the line reads `Draft PR #2295 is the Heads maintainer's fix.` The final body is the round's cut-body.md byte for byte (answers in round-1/RESPONSES.md).
