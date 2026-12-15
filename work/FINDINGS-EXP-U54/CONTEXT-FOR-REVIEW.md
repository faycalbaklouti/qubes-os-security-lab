# Context for the review of the OpenBSD template pages (round 8)

## What you are judging

Thirteen new Markdown pages for our own public audit tracker, `faycalbaklouti/qubes-os-security-lab`. They are tracker documents, not a pull request or an issue for another project, and nothing in them is sent to the audited project. The pages are one advisory (`advisories/04-community-projects/01-MEDIUM-...md`), the README of that new folder, one audit notes page (`docs/audits/openbsd-drop1-2026-12-14.md`), nine proof READMEs for tester drop 1 and one proof README for tester drop 2.

In this round the artifact is `pages-delta-since-round5.diff`: a word diff of all 13 pages between the text that round 5 judged and the text as it will be published. `{+...+}` marks added words and `[-...-]` removed ones, and each hunk shows its whole paragraph. Rounds 1, 2 and 5 judged all 13 pages in full with critics from two model families, and rounds 6 and 7 had GPT 6.3 Astra judge the full current set; every point of every round is answered. So this round judges every change since round 5. The full current pages are in the evidence directory below, for the text around a change.

## Where the evidence is

- The 13 pages with their 58 logs and scripts, laid out as in the tracker: `/srv/lanes/council/FINDINGS-EXP-U54/evidence/` (for example `/srv/lanes/council/FINDINGS-EXP-U54/evidence/proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/`). Open the logs and scripts that a claim needs; you don't need to read all of them. Please don't write in that directory.
- The same files as one patch: `/srv/lanes/FINDINGS-EXP-U54/docs.patch` (550 KB), and the 13 pages alone as `/srv/lanes/FINDINGS-EXP-U54/docs-pages.patch`.
- The project's source at both tags: the git clone `/srv/lanes/FINDINGS-EXP-U54/upstream-clone`, for example `git -C /srv/lanes/FINDINGS-EXP-U54/upstream-clone show openbsd-drop2:<path>`. Read only.
- `SOURCE-EXCERPTS.md`: the source lines behind two drop 2 claims that the logs show only in part.
- `PLAN.md`: the decisions behind the pages and the options that were weighed.
- `RESPONSES-round-7.md`: the answer to every point of round 7, with the log lines behind each fix, and the three points that stay rejected. The answers to the earlier rounds are in `/srv/lanes/FINDINGS-EXP-U54/` (`RESPONSES.md`, `RESPONSES-round-3.md`, `RESPONSES-round-5.md`, `RESPONSES-round-6.md`), and `REDO-NOTES.md` there says why round 5 replaced rounds 3 and 4.

## The rounds so far

Rounds 1 and 2 judged the text of Claude Fable 5.2. Rounds 3 and 4 judged text that Claude Opus 5.5 wrote while Fable 5.2 was down; that text was redone by Claude Fable 5.1 and Claude Opus 5.5, and round 5 replaced rounds 3 and 4. Round 5 had two valid critiques with 14 blocking points. Rounds 6 and 7 had one valid critique each, GPT 6.3 Astra, with 7 and 5 blocking points, because both Gemini critics ran out of their 900 seconds on the full set of pages. Every point was answered and the pages revised. `git diff --shortstat`: 71 files changed, 9321 insertions.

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
- `render_md.py --check`: no error on any page, including the anchors `#workaround` and `#verify`.
- A scan of all 71 files against the addresses of the lab hosts and this host, host names, instance IDs, lane names and internal paths: no match.
- `docs.patch` applies with `git apply --check` to the tracker head `9f1cb76a`.

## Points kept as they are

- The tag `sec:mid` came with the brief from the priority judge, and this lane does not re-rate it.
- The logs keep the lock and log paths of the test hosts, because the brief limits the scrubbing of evidence to host names, IP addresses, instance IDs and lane names.
- Separate lanes audited drop 2 live after these pages were drafted. Their logs are not published yet, so the pages keep their own image and source evidence for drop 2 and claim nothing from those runs.

## What to look for

1. Any sentence that claims more than the logs, the scripts or the cited source show, or states an inference as an observation. The drop 2 lines rest on the image or the source, never on a run.
2. Any number, hash, time, command or quoted line that does not match the logs or the scripts, and any instruction that a reader could not follow as written.
3. Whether the advisory states its four grounds from evidence for both drops, and whether any `bug` page makes a security claim.
4. Anything a tester or the project's maintainer would misread, and anything that repeats or distracts.
