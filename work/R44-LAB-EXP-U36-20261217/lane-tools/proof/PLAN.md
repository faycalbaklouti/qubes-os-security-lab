# Plan: add the R4.4 results to the EXP-U36 live-verdict proof page

The proof page `QubesOS__EXP-U36-live-verdict/README.md` (tracker `faycalbaklouti/qubes-os-security-lab`, not yet published) reports one run on Qubes OS 4.3.2, and its R4.4 column says "not run" for every item. This lane runs the same plan on an R4.4 development build for items 01, 02, 05 and 06, with new GPT 6.3 Astra verdicts, and the page has to show those results.

## Options

1. Rewrite the page in place from the facts of both runs. The summary table keeps one row per item, with the 4.3.2 verdict and the R4.4 verdict side by side. Each item section gives its R4.4 verdict and the few decisive lines, under the 4.3.2 result it already has. The environment section gets a second table for the R4.4 build, and the model table lists the steps of both runs.
2. Keep the page as it is and add one "R4.4 run" section at the end with its own table and excerpts.
3. Write a second proof page for the R4.4 run and link the two.

## Trade-offs

- Option 1 gives the reader one table that answers "what happened on each release" at a glance. The text describes the current state, with no "added later" layer. The cost is a full rewrite and a new review of the whole page.
- Option 2 is the least work, but it stacks a second report under the first. The summary table would still say "not run" for R4.4, or need an edit anyway. That is the editing diary our rules forbid (AGENTS.md rule 4: current state only; description skill D2.9: regenerate, don't append).
- Option 3 repeats the method, the qube-name table and the plan link on two pages that then have to be kept in sync. It also splits the one question the reader has (does each behaviour exist, on which release) across two pages.

## Preferred option and evidence

Option 1. The brief asks to "add the B results to the proof folder ... (a Claude-written README update)", so it is one folder and one page. The page is not published yet, so no permalink depends on its current text. Our rules for every page are current state only and regenerate, don't append (AGENTS.md rule 4, qubes-description-quality D2.9).

## What the page will and won't say

- Verdicts come only from the judging model's answer files, quoted as given; the runner judges nothing.
- Item 05: the functional answers GPT gives, or its decline, recorded as the result.
- Items 03 and 04 on R4.4: "not run", because this run covered items 01, 02 and 06, which needed features missing from the tested 4.3.2 build, and item 05.
- Each run's records are linked separately: the verdict input, the answer file, the model record, the transcript, the environment files and each item's raw folder. A script checks that every quoted verdict line appears verbatim in its answer file and that every relative link points to a file in the folder.
- The R4.4 build: release, core package versions after the update, and that it ran in a nested VM with KSM off at the host. Every proof states the KSM state where its test ran, so the environment table names it; no R4.4 result is a timing result.
- Role names for throwaway qubes and `dom0` for the host in excerpts; the raw logs keep the original names. No lab host names, IP addresses or lane IDs in the text.
- One model table for both runs, with steps labelled by run, and the one-sentence AI disclosure at the end; no separate "Models used:" paragraph.

## Decision after round 1

Option 1, as the critic also chose. Both blocking points are answered above (wording of the 03/04 line, links to each run's records with a verbatim check), and every non-blocking point is accepted (`round-1/RESPONSES.md`). The next round judges the finished page (`--kind prose`).
