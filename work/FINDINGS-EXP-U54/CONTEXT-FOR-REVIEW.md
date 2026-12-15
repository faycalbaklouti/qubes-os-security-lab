# Context for the review of the OpenBSD template pages (round 12)

## What you are judging

Twelve new Markdown pages for our own public audit tracker, `faycalbaklouti/qubes-os-security-lab`. They are tracker documents, not a pull request or an issue for another project, and nothing in them is sent to the audited project. The pages are one advisory (`advisories/04-community-projects/01-MEDIUM-...md`), one audit notes page (`docs/audits/openbsd-drop1-2026-12-14.md`), nine proof READMEs for tester drop 1 and one proof README for tester drop 2.

Earlier rounds also judged a README for the folder `advisories/04-community-projects/`. That page is no longer part of the change: another lane has since created the folder with its own README for three qubes-mcp advisories, numbered 02 to 04, and existing index pages are not edited by this change. The advisory keeps the number 01, so the one MEDIUM page sorts above the three LOW ones. Please don't judge the other lane's README.

Round 11 judged every change since round 5 and was clean, with three valid critiques (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon) and no blocking point. In this round the artifact is `pages-delta-since-round11.diff`: a word diff of the 12 pages between the text that round 11 judged and the text as it will be published. It adds Gemini 4 Carbon to the review list of every `Models used:` line, because Carbon gave its first valid critique in round 11, and it applies four non-blocking points of round 11. `RESPONSES-round-11.md` gives every answer. The context file `pages-delta-since-round5.diff` is the word diff since round 5, which round 11 judged. `{+...+}` marks added words and `[-...-]` removed ones, and each hunk shows its whole paragraph. Rounds 1, 2 and 5 judged all pages in full with critics from two model families, rounds 6 and 7 had GPT 6.3 Astra judge the full set, and rounds 8 to 11 judged every change since round 5. So this round judges only what changed after the clean round 11.

## Where the evidence is

- The 12 pages with their 58 logs and scripts, laid out as in the tracker: `/srv/lanes/council/FINDINGS-EXP-U54/evidence/` (for example `/srv/lanes/council/FINDINGS-EXP-U54/evidence/proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/scripts/`). Open the logs and scripts that a claim needs; you don't need to read all of them. Please don't write in that directory.
- The same files as one patch: `/srv/lanes/FINDINGS-EXP-U54/docs.patch` (550 KB), and the 12 pages alone as `/srv/lanes/FINDINGS-EXP-U54/docs-pages.patch`.
- The project's source at both tags: the git clone `/srv/lanes/FINDINGS-EXP-U54/upstream-clone`, for example `git -C /srv/lanes/FINDINGS-EXP-U54/upstream-clone show openbsd-drop2:<path>`. Read only.
- `SOURCE-EXCERPTS.md`: the source lines behind two drop 2 claims that the logs show only in part.
- `PLAN.md`: the decisions behind the pages and the options that were weighed. Decisions 1 and 6 carry notes of rounds 8 and 9.
- The project's image recipe at the drop 1 tag, `openbsd/template/mkimg-tmplx-openbsd-rel.sh` line 56, removes the build-only service file and the helper directory that the leftovers rows name (see `RESPONSES-round-10.md`).
- The answers to the earlier rounds are in `/srv/lanes/FINDINGS-EXP-U54/` (`RESPONSES.md`, `RESPONSES-round-3.md`, `RESPONSES-round-5.md` to `RESPONSES-round-8.md`), and `REDO-NOTES.md` there says why round 5 replaced rounds 3 and 4.

## The rounds so far

Rounds 1 and 2 judged the text of Claude Fable 5.2. Rounds 3 and 4 judged text that Claude Opus 5.5 wrote while Fable 5.2 was down; that text was redone by Claude Fable 5.1 and Claude Opus 5.5, and round 5 replaced rounds 3 and 4. Round 5 had two valid critiques with 14 blocking points. Rounds 6 and 7 had one valid critique each, GPT 6.3 Astra, with 7 and 5 blocking points, because both Gemini critics ran out of their 900 seconds on the full set of pages. Round 8 had two valid critiques, GPT 6.3 Astra and Gemini 4 Neon, with 8 blocking points between them, two of them the same. Round 9 had the same two critics: Astra raised 1 blocking point, and Neon raised none ("ready after the non-blocking changes"). Round 10 had the same two critics again, with one blocking point each. Round 11 was clean. Every point was answered. `git diff --shortstat`: 70 files changed, 9313 insertions.

## What the pages must contain

- Advisory: the four security grounds first (attacker and what they control, boundary, precondition, what was shown), then impact in plain words, an "Am I affected?" check, the workaround, the verify command, and the fix state.
- Proof README: what was shown first, the setup with versions and whether KSM was on, how to reproduce, the observation, what was not tested, and the logs and scripts beside it.
- Audit notes: what was audited, how, a table of every finding with verdict, tag and where it went, and what was checked and found clean. Where the second run corrected the first, the second run's verdict wins and the page says so.
- Every page ends with a `Models used:` line, and model names appear nowhere else.
- No lab host names, IP addresses of lab hosts, instance IDs or internal lane names. Qube names are role names.
- No existing index page is edited, so no other tracker page links these pages yet.

## Which norms apply

These pages are closer to documentation and advisories than to a PR description, so the size and shape norms for PR bodies don't apply. These do: the D0 word, sentence and text checks of `qubes-description-quality`; its D4 and `SECURITY-WRITING.md` for the security grounds and severity wording; scope (T7), so that each claim stays within its evidence and an inference carries "probably" and its reason; the claim bar; and no exploit recipe beyond what a reader needs to check a claim.

## Checked mechanically

- `style-check --kind issue` on each page: no FAIL. The remaining WARNs are S6 on the `Models used:` lines, which is the required disclosure form, and W11 on two lines of the drop 2 page that name the subdirectories its first script deletes and the log lines a reader must look for.
- `render_md.py --check`: no error on any page, including the anchors `#workaround`, `#verify`, `#how-the-logs-were-prepared` and `#8-source-against-image`. Phone renders of the changed tables and code blocks show no sideways scroll outside the code blocks.
- A scan of all 70 files against the nine addresses of the lab hosts and this host, host names, instance IDs, lane names and internal paths: no match.
- `docs.patch` applies with `git apply --check` to a clean index of the tracker head `45fe6205`, and none of its 70 paths exists there.

## Points kept as they are

- The tag `sec:mid` came with the brief from the priority judge, and this lane does not re-rate it.
- The logs keep the lock and log paths of the test hosts, because the brief limits the scrubbing of evidence to host names, IP addresses, instance IDs and lane names.
- Separate lanes audited drop 2 live after these pages were drafted. Their logs are not published yet, so the pages keep their own image and source evidence for drop 2 and claim nothing from those runs.

## What to look for

1. Any sentence that claims more than the logs, the scripts or the cited source show, or states an inference as an observation. The drop 2 lines rest on the image or the source, never on a run.
2. Any number, hash, time, command or quoted line that does not match the logs or the scripts, and any instruction that a reader could not follow as written.
3. Whether the advisory states its four grounds from evidence for both drops, and whether any `bug` page makes a security claim.
4. Anything a tester or the project's maintainer would misread, and anything that repeats or distracts.
