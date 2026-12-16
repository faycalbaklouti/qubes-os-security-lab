# RESUBMIT-V3-doc: lane notes

Lane RESUBMIT-V3-doc, 16 Dec 2026. Writer model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`); the writer gate moved the lane off Fable at 03:44:04Z (`family.note`: "Fable unavailable at start"). At about 04:00Z the retry engine moved the session to the other route of the same model, `ai-gateway-anthropic/claude-opus-5-5`, after a provider error; it is still Claude Opus 5.5.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (sections read as needed) 2026-12-16T03:46Z
guide read: qubes-doc 2026-12-16T03:46Z (`qubes-code-quality/references/repos/qubes-doc.md`, `families/docs.md`, `qubes-description-quality/references/doc-style.md`)

## State read

- GitHub snapshot `GITHUB-SNAPSHOT/INDEX.json`, `taken_at` 2026-12-16T03:03:15Z: #1787 open, head `d7a88f06d8549fb1d0694e9b298017bcdbd75a06`, #1788 open, head `714f8ec8387bfdac9841c13996f960ca8f1db35d`, both mergeable, base `main`, no label, no comment, no review, no linked issue.
- `git fetch` of `pull/1787/head`, `pull/1788/head`, `main` and `r4.3` at 03:55Z: `main` is still `43dfee9c459220c6460312505deecd9e7cc1e681` (9 Dec). Both PR heads have `main` as parent and one commit, signed with C639016166787AC6, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- Trees: #1787 `a21020259af9b1281331ed85d577d952d69df073`, #1788 `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`. These are the trees that lane RESUBMIT-CODE-doc tested end to end and that the shape rounds `COUNCIL/RESUBMIT-doc-1787/round-3` and `COUNCIL/RESUBMIT-doc-1788/round-3` reviewed (`TREE` files there; proof READMEs: "tested tree").

## Duplicate check

- `tracker/docs/submissions.md` lines 40-41: the two PRs themselves, nothing else on these pages. JUDGE-QUEUE: `items/RESUBMIT-CODE-doc-1787.json` and `-1788.json` (posted 15 Dec, `done/RESUBMIT-CODE-doc-178*.md`), `done/EXP-U28-qubes-doc-*` (the first posts), `held-archive/RESUBMIT-CODE-doc-1788.title-wired-*` (an old title hold, cleared). No RESUBMIT-V3-doc item existed before this lane.
- These items revise our own open PRs; nothing new is opened.

## Who wrote the code that is kept

`/srv/lanes/RESUBMIT-CODE-doc/out.jsonl` on aws2: 279 of 279 assistant `message_end` records are `claude-fable-5-2` (provider `anthropic`), counted 03:58Z. In that transcript the lane edited both pages itself in a checkout made from `main`: the firewall page's two lines at record 30775 (an `edit` call changing `*` to `+444` twice); the restore page at record 31197 (first form), 57926 (the `mktemp` form that ships), 97359 and 105147 (quotes around `$f_enc` added and taken out again). The same two firewall lines were first written by Claude Opus 5.5 in lane EXP-U28 (RESUBMIT-ATTRIB/attribution.json, entry QubesOS/qubes-doc#1787, step patch), but the shipped commit's lines were typed again by Fable in its own checkout.

## This lane's own transcript

`/srv/lanes/RESUBMIT-V3-doc/out.jsonl`: every assistant record so far is `claude-opus-5-5` (provider `anthropic`); the count at the end goes into SUMMARY.md.

## Checks run here (03:57Z)

- `style-check --kind commit-msg --repo QubesOS/qubes-doc` on both commit messages as committed: 0 failures, 0 warnings (`PR-*/style-commit-msg.txt`). One `[low]` INFO on #1788 (S2 on "Steps 6 and 8 extract ..."): the subject is three words; nothing to change.
- `style-check --kind shape --git <checkout> --base origin/main` on both heads: 0 failures, 0 warnings (`PR-*/style-shape.txt`).
- `git diff --shortstat origin/main pr/N`: #1787 `1 file changed, 2 insertions(+), 2 deletions(-)`, #1788 `1 file changed, 6 insertions(+), 2 deletions(-)`. Unchanged by this lane.
- spaCy isn't installed on aws2, so the D0 linguistic detectors that need it are skipped; I read the texts against D0 myself.

## Councils and texts (04:00-04:25Z)

- Shape rounds (GPT 6.3 Astra) on both kept trees: ship, 0 blocking. Plan rounds (GPT 6.3 Astra): 3 blocking points each, answered in `RESPONSES.md`; the plans were revised (one plain fold per run, accurate test-setup wording, proof README updated for the signed head and the disclosure, the release moved into the testing fold).
- `git diff --shortstat` against `main` before and after every round: #1787 `2 insertions, 2 deletions`, #1788 `6 insertions, 2 deletions`; the code never changed.
- The writer (`prose_writer.py`, Claude Opus 5.5) ran three times per PR. Attempt 1 failed `style-check` on the grounds (#1787: what they control; #1788: attacker and what was shown); attempt 2 still failed for #1787 and carried "This PR" and "This change". After each attempt I sharpened the fact sheets (grounds wording, a "How to word it" section); attempt 3 passed for both.
- Prose round 1 (cut-only, GPT 6.3 Astra): clean for both. In #1788 a cut removed "can modify" from the grounds; restored. My disclosure sentences had a semicolon (and #1788's was too long), so I rewrote them and ran prose round 2 on the result: clean for both. `body.md` is round 2's cut text byte for byte.
- Read the Docs commit status on both heads (anonymous API, 04:08Z): success. After that the anonymous API quota was exhausted (403, remaining 0) at about 04:24Z; `git ls-remote` at 04:24Z showed both heads and `main` unchanged, and the snapshot of 04:07:35Z shows no comment, review or label on either PR.
