# Plan: publish the OpenBSD drop 1 audit in the tracker

Problem. The audit of the community OpenBSD 8.0 template (Nio692001/qubes-bsd-guests, tag `openbsd-drop1`) found one security issue and seven other bugs, and a second run checked each of them. The tracker has nothing about it yet, and readers of the Qubes forum are waiting for the results.

The publishing brief fixes the layout: one advisory page per security finding, one proof folder per finding or tested claim, one audit notes page for everything else, raw logs beside each README, and no edits to existing index pages. The pages were drafted under that layout before this record was written. The decisions that were left to the author follow, each with the options that were weighed.

## Decisions

1. Folder of the advisory.
   - `advisories/01-in-qubes-threat-model-qsb/`: rejected. The template is not part of Qubes OS, and the finding is OpenBSD's own public errata.
   - `advisories/02-outside-threat-model-worth-fixing/`: rejected. That folder is for Qubes components.
   - A new `advisories/04-community-projects/` with a short README: chosen. The brief names it for third-party projects.
   - Update of 15 December, 21:30 UTC: another lane has since created that folder with its own README (tracker commit `ae831e67`, three qubes-mcp advisories numbered 02 to 04). That README is now an existing index page, which the brief says not to edit, so this change adds only the advisory. It keeps the free number 01, which puts the one MEDIUM page above the three LOW ones, as the tracker's most-critical-first rule asks. The documentation lanes add its row to that README.
2. Which findings are `sec`.
   - Only the missing base patches: chosen. Attacker, boundary, precondition and what was shown can each be filled from the logs.
   - The SSH listener and the open packet filter too: rejected. No login is possible as shipped, so no break was shown. It stays `bug:mid`, and the page says why.
   - The update check too: rejected. It is a functional gap that hides the first finding. It stays `bug:mid` and is linked from the advisory.
3. How the two runs appear.
   - Final verdicts only: rejected, because the brief asks that corrections are visible.
   - Verdicts plus one table of what the second run narrowed or corrected: chosen.
   - The history of both runs: rejected. The logs carry it.
4. How much evidence is visible on a page.
   - Links only: rejected. A reader should see the decisive lines without opening a log.
   - A few decisive lines in code blocks, the rest behind links: chosen.
   - Whole logs in folds: rejected. The logs are files in the same folder, and folds would duplicate them.
5. Proposed fixes.
   - None: rejected. Testers and the project's maintainer can act on a short proposal.
   - Short proposals marked as not built or tested: chosen. No patch is published, because none was built.
6. Shared logs.
   - A copy in every folder that cites them: rejected.
   - One home per log, linked from the other folders: chosen. The image inspection and update logs live in the base-errata folder. The logs that several findings share, their scripts and the second run's three scripts live in the folder of checks that held. The scripts behind the logs of one finding stay in that finding's folder, apart from the small converter that made the errata list of the base patches folder.
7. Page shape.
   - Tables of two or three narrow columns, full hashes in code blocks, role names for qubes, and the KSM state on every proof page: chosen, because the tracker's proof rule asks for the KSM state and the pages must read on a phone.
8. Tester drop 2, released on 15 December 2026, after round 2.
   - Publish the drop 1 pages unchanged: rejected. Testers already run drop 2, so the advisory's fix state and the audit notes would be out of date on the day they go out.
   - Mention drop 2 without checking it: rejected. Whether drop 2 still lacks the patches is the first question a tester asks, and the package, image and source answer it without a Qubes OS system.
   - Read the drop 2 package, image and source the way the first run read drop 1, in a proof folder of its own: chosen. The advisory covers both drops, the audit notes get one short table, and each finding page gets a short drop 2 section. Drop 2 was not installed or booted, and each drop 2 sentence says that it rests on the image or the source.

## Trade-offs

- Twelve pages are more to read than one. The audit notes page is the entry point and links every folder, so a reader can stop there.
- The advisory repeats a few lines of its proof folder. It has to stand alone for a tester who only wants the check and the workaround.
- Proposals that were not built can be wrong. Each one says so, and none is offered as a patch.

## What the readers prefer, with evidence

- The tracker's own rules (AGENTS.md section 4): plain English, the "Am I affected?" check, the workaround and the verify command on every advisory, and most important issues first.
- The claim bar of 30 November: no impact beyond what was shown. So only finding 1 is `sec`, and its page says what was not shown.
- `qubes-description-quality` D4.1: the security grounds come first, in the project's form.
- The user's rule of 14 December that a security label needs its four grounds in the first lines.

## Choice

Options chosen as marked above. Council rounds run on the pages as written (`--kind prose`), with this plan as context.
