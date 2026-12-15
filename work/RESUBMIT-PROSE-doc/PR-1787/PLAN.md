# Plan: new description of QubesOS/qubes-doc#1787 (text and title only)

Text author: Claude Fable 5.2, lane RESUBMIT-PROSE-doc. The code is settled: commit `a7918c81`, tree `a2102025` (lane RESUBMIT-CODE-doc, council RESUBMIT-doc-1787, shape round clean). This plan is about the description and the title that a judge applies together with that commit. Facts: the code lane's `PR-1787/FACTS.md`. Diff: its patch file. The PR has no comment, review or label (snapshot of 14 Dec 19:17 UTC), so nobody has quoted a sentence of the body that is there now. This is the plan's second version: no critic had read the first one when the plan round for the sister item (RESUBMIT-PROSE-doc-1788) ended, and what that round found applies here too, so the plan takes it in before its own round.

## Problem

The body on the PR describes the earlier head and breaks the rules of 14 Dec: it says "examples 2 to 4 work" against its own fold, claims "a stock app qube runs none", has no model line and links the proof of the earlier head. The new text has to say what the page gets wrong, on what grounds this is a security item, and how the two changed lines were checked, each fact once.

## Options

A. The commit body, one verification sentence, the trailer (D2.1 allows this for a one-commit PR).
   - For: the shortest text.
   - Against: the commit body opens with the rule syntax, and it has no security grounds. A `sec` item states them in its first lines (D4.1; the user on 14 Dec about qubes-issues#11412).

B. Four short paragraphs, one sentence on r4.3, the folds, the trailer: (1) what the page gets wrong; (2) the grounds as plain prose with the attacker as subject; (3) the cause and the example 3 effect; (4) where it ran, two verbatim journal lines, the result, one untested item, the proof link. About 215 words of prose.
   - For: the example 3 effect is a check a reviewer can do by reading the page, and the two journal lines are the before and after of the claim.
   - Against: longer than the maintainers' own security-relevant PRs (median 27 visible words, p90 133; `PRS.md` section 6).

C. B without the journal lines and without the example 3 effect. About 150 words.
   - For: nearest to the repository's norm (89 merged PRs, median 14 visible words, p90 54).
   - Against: it drops the one point that needs no test system to check, which the critics of the code lane's council asked to have in the text (FACTS, notes), and the reviewer has to open a fold to see dom0's decision.

## What the maintainers would prefer

- Terse texts: "AI-assisted is one thing, but unfiltered LLM output is another" (Marek, 14 Dec); "reading descriptions feels like a burden, due to repetitiveness" (Ben, qubes-core-admin#905); "Same here, only the first sentence is relevant." (parulin, qubes-doc#1676).
- Steps that were run, and where: "I tested your instructions on Qubes 4.3, with a debian template" (qubes-doc#1631).
- Security statements as plain sentences with the attacker as subject and the affected configuration stated directly (`security-writing.md`, sections 2 and 3; QSB-099 for a service that is off by default). The security sentences quoted from their own commits and PRs are plain prose (`examples.md`, section 3).

So B, cut to one statement per fact, unless the council finds that the journal lines don't earn their place (then B without them).

## Planned visible text (for the council to mark up)

> The firewall page shows how to open a single TCP port to another qube, but the policy rules in its first two examples open every port.
>
> A compromised client qube, which controls only its own qrexec calls, can connect to every TCP port that listens on 127.0.0.1 in the target qube. The user meant the qrexec policy in dom0 to open one port. This needs a rule from these examples and a second service on 127.0.0.1 in the target qube, which the stock Fedora 44 app qube in the test didn't run. Shown on Qubes OS 4.3.2: a service on port 8443, which no rule names, answered the client qube.
>
> Both rules have `*` as the argument, which matches every port. The rule of example 1 also matches port 445 before the rule that example 3 adds below it, so that port never reaches `mytcp-service-bis`.
>
> I ran the four examples on Qubes OS 4.3.2 with three throwaway qubes, named here as on the page. With the rule from the page and then with `+444`, dom0 logged a call to port 8443 as:
>
> (two verbatim lines: `... qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service` and `... denied: denied by policy /etc/qubes/policy.d/90-default.policy:22`)
>
> With `+444`, all four examples worked and port 445 reached `mytcp-service-bis`. Debian templates were not tested. Logs: (permalink of the proof README)
>
> The same file is on `r4.3` (blob `7db65f79`), and the commit applies there unchanged.

## Decisions for the council to check

1. The first sentence states what a reader of the page gets, with no rule syntax. The cause comes in paragraph 3.
2. No "Security grounds:" label: the four grounds are plain sentences in paragraph 2 (attacker and what they control, the boundary, the precondition, what was shown).
3. One term for the address: 127.0.0.1, as in the commit message. The stock qube listens on 127.0.0.53 and 127.0.0.54, so "localhost" would blur the precondition.
4. No sentence restates the diff ("both rules now have `+444`"). The result with `+444` is in paragraph 4.
5. The one untested item is Debian templates, because reviewers of this repository test on Debian (#1631). The `sys-gui-vnc` setup that `gui-domain.rst` sends to this section stays in the proof README.
6. r4.3: one plain statement before the folds, with the blob id so that it can be checked from the text. The file was the same blob on both branches on 14 Dec 19:58 UTC.
7. Folds: four (page as written, with the change, change reverted, documentation build), cut from the published log by line range, each with a link to those lines of the raw log. The line "KSM run flag: 0" of the environment block is replaced by `[...]` and the fold says so, because the checker fails a text that names KSM without a timing or memory claim (D2.5, D6 row 8). Test qubes carry the names from the page, as in the published log.
8. Title: "Limit qubes.ConnectTCP examples to one port [sec:low]", the new commit subject plus the unchanged tag (D2.1, D6 row 11). No kind change is recorded for this PR.
9. Model line, compiled at the end from the records: finding by Claude Opus 5.5 and verification by Claude Fable 5.2 (`RESUBMIT-ATTRIB/attribution.json`, entry QubesOS/qubes-doc#1787); patch by Claude Opus 5.5 and Claude Fable 5.2 (the two changed lines are those of the first patch, which the attribution gives to Claude Opus 5.5, and the commit that ships is the code lane's); review by the critics that the council summaries name, this council included; text by Claude Fable 5.2. The published proof README still says the finder's version is unknown. That goes into the lane summary as a tracker follow-up.

## Checks

`style-check --kind pr-body --repo QubesOS/qubes-doc` with the title: no FAIL, one sentence per WARN. D6 rows 1 to 14. Every number and claim is on the linked proof page or in the linked logs, and the r4.3 statement can be checked from the blob id. The body stays under 65,536 characters.

## Choice (after round 1)

B without the two journal lines, one statement per fact. All three valid critiques chose B (GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Carbon; Gemini 4 Neon returned nothing). Carbon blocked on the journal lines and on the repeated wildcard point, and the maintainers' own short texts decide that (`PRS.md` section 6). Decisions that changed:

- Sentence 1 says what the client qube can reach ("every TCP service that listens on 127.0.0.1 in the target qube, not just port 444"), not that rules "open" ports (decision 1).
- The attacker sentence says what the qube chooses (the port in its own qrexec calls) and names the policy in dom0. "The user meant ..." is gone. The listener precondition and the stock qube are two sentences in the first person. The release is named once (decision 2).
- Paragraph 3 no longer explains what `*` matches. It ends with what the page now says: both rules name port 444, as the rule of example 3 names 445 (decision 4, changed on the repository guide's "say what the page now says").
- No journal lines. Paragraph 4 says that dom0 denied the request for port 8443 in both examples.
- r4.3: no blob id in the text. A fifth fold shows the comparison and `git apply --check` on r4.3, run on 14 Dec 21:06 UTC (decision 6).
- Folds: summaries with the actor as subject, a permalink first, the naming note and the line number of the one omitted line in fold 1 (decision 7).
- Model line: the reviewers now include Gemini 4 Carbon. The evidence for the finder and the patch step is in `ATTRIBUTION-EVIDENCE.md` (decision 9).

Answers to every point: `COUNCIL/RESUBMIT-PROSE-doc-1787/round-1/RESPONSES.md`.

## Session 2 (15 Dec 2026, Claude Opus 5.5)

The writer gate moved the lane from Claude Fable 5.2 to Claude Opus 5.5 at 10:04 UTC. Round 4 of 14 Dec ended incomplete, with one valid critique and no blocking point. Its points are answered in `RESPONSES-round-4-first-attempt.md`: two sentences of paragraph 2 (now three), one of paragraph 3, the note of fold 1 and the text step of the model line changed, nothing else. Round 4 runs again on that text with `--author anthropic/claude-opus-5-5`. The option chosen after round 1 stands.
