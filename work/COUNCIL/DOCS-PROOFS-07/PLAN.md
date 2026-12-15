# Plan: rewrite 26 proof pages of the audit tracker

Item DOCS-PROOFS-07, repository `faycalbaklouti/qubes-os-security-lab`, base commit `57913c40`. Author: Claude Fable 5.2. The 26 pages are listed in `FILES.all`. Nothing goes to another project. The result is one patch, which the tracker's publisher applies.

## Problem

Issues, pull requests and mails link these pages, so a reader arrives to check one claim. Today most pages open with a commit id or a paragraph of code names. Result tables scroll sideways at phone width (the phone capture of page 191 hides the column with the fixed build). On most pages file names are not links. Several statements are out of date.

## Options

A. Light edit. Keep the structure of each page. Fix sentences, the tables that overflow and the stale statements.

B. A common reading order, with sections that follow the evidence each page has:
1. Title: what was shown, with the upstream item.
2. Lead: the observation, what the change does to it, where the test ran in plain words, and the one limit that changes how the result reads. It links the full log.
3. One status line.
4. `Result`, `How it was run`, `Versions`, `Files`, `Not covered`. A section exists only where the page has that material. The four short pages stay short.

C. B, plus a screenshot and a log excerpt on every page.

## Trade-offs

- A changes the fewest lines, so it is the least likely to change a fact. The result, the versions and the logs stay in a different place on each page.
- B has a large diff. The checks below carry that risk. A reader finds the result and the raw logs in the same place on every page.
- C repeats logs that are one click away, and a copy can drift from its log.

## Decisions

1. Status line. A final state is a dated event ("merged on 12 December 2026"). An open item reads "open when checked on 14 December 2026". Where no pull request was opened, the line says so and links the tracker page that gives the reason. Each state comes from `docs/submissions.md`, the GitHub snapshot of 19:17 UTC, a judge-queue note, or one of seven API reads at about 20:08 UTC. Alternative: no status line.
2. Tables. A table stays only if it shows no sideways scroll at 390 px, measured per table. Cells hold plain words and short values. The exact output follows the table in a fenced block copied from the raw log, labeled with its build and linked to that log. Full commit ids, hashes and long file names go into lists and paragraphs, which wrap.
3. Names of test qubes. Prose and tables use the role (test qube, client qube, net qube). Recorded blocks keep the recorded names. Where a reader needs it to follow a log, the page says once that names beginning with `e2e-` are the test qubes.
4. Where it ran. Every page keeps whether the run was on physical hardware or on Qubes OS inside QEMU/KVM, the KSM state, and its note on package freshness. The word "lab" and host aliases leave the prose. The facts stay.
5. Screenshots. A before and after pair is embedded only where the result is a state of the screen (pages 193, 196, 199, 10621, 10936 and 11356), and only after I looked at each image. Other screenshots are linked under `Files`. Images that a page embeds today stay.
6. Comparisons. Only a page with paired runs gets before and after columns. A page that reproduces an issue (11348), diagnoses one (11050), measures (11369) or lists unit-test logs says what was observed.
7. Page 11369 has three tables wider than the desktop view and one table row of 796 characters. Each of its four items gets its own short section with a small table. Every number stays.
8. Short pages (11371-11372, 11373, 11374, 11375-11376). The lead says what the logs show, after I read each log. The issue, its pull request, the live trace and the record of that pull request are linked. Byte counts stay in the file list.
9. Terms. New prose uses the Qubes glossary (qube, app qube, template, disposable, net qube, dom0) and American spelling. Identifiers and recorded text keep their spelling.
10. Trailer. Each page ends with `Models used: ...` and `Written with AI assistance.`, as the four proof pages that already carry these lines do. A test step names a model only where a record names it. Two test records do. Elsewhere the line says the record doesn't name the model.
11. A stale statement is corrected only from a named source. `SUMMARY.md` lists each correction with the old wording, the source and the new wording.

## Corrections known so far

- 11348: the fix, QubesOS/qubes-core-admin#1005, was merged on 12 December 2026 (API).
- xfce4-screensaver-popups: the page names no pull request. QubesOS/qubes-gui-daemon#201 was opened on 13 December. Its diff has the same changed lines as the two patch files in the folder (compared).
- 10621 and 10936: QubesOS/qubes-core-agent-linux#716 and QubesOS/qubes-linux-utils#157 were opened on 13 December. Each diff equals the patch file in its folder (compared).
- 11050: a maintainer answered our comment on 13 December: the report is about unlocking, which this run did not test. The page says so in its lead.
- 11354: the page says no RPM was built and no Qubes OS system was booted with the patched hypervisor. The record of QubesOS/qubes-vmm-xen#226 did both, and the page now links it.
- 11350: a second pull request, QubesOS/qubes-core-agent-linux#712, covers templates that are already installed.
- mapnotify, the two tray-icon pages and the grant-cap page: no pull request was opened. The grant-cap page puts a calculated figure (using up the grant maptrack table of dom0) under "Verified Mechanism". The coverage page of the tracker says that this was not shown. The page will separate what was measured from what was calculated.

## Checks before the patch is delivered

1. Every fenced block of the base page is byte-identical in the new page. Only a missing language tag may be added.
2. Every code span, number, version, hash, commit id and link target of the base page is in the new page, or in a per-page exception list with its reason.
3. Every excerpt I add is found line by line in the log it names.
4. I read each page side by side with its base for the direction of each result, the build each result belongs to, negations, where it ran, KSM and limits.
5. `render_md.py --check` reports no error. I look at every page at 1280 and 390 px, light and dark, folds closed and open.
6. `style-check --kind issue` reports no FAIL outside fenced blocks kept byte for byte, and `SUMMARY.md` answers each WARN.
7. Council prose rounds on the patch, by other model families, until one is clean.

## Which option the owner would prefer

B. The owner asked for "better prose and visual design for clarity of the rendered markdown". The brief asks to "lead with what was shown and where the raw logs are" and for tables "narrow enough for a phone". Qubes reviewers ask for the same order: "The user facing material should be at the head" (unman, https://github.com/QubesOS/qubes-posts/pull/146). They prefer a list or prose where a table renders badly on mobile (https://github.com/QubesOS/qubes-doc/pull/1589, https://github.com/QubesOS/qubes-doc/pull/1677). C fails the owner's rule that nothing is included only to have it (rule 6b in AGENTS.md).

## Choice

B. All three critics of round 1 chose it, with changes. `round-1/RESPONSES.md` answers every point. These decisions replace the ones above where they differ:

1. Upstream state. A page states a merge or a closure as a dated event, and "no pull request had been opened when checked on <date>" where that applies. An open item is linked without a state. A final read just before the patch is built confirms that no linked item has been merged or closed since.
2. Results. Each case gets a short heading and a two-column table (build, what happened), or a plain list. A wider table stays only where a script measures no sideways scroll at 390 px. No log block is copied under a table. The excerpt files that a folder already holds are linked. An added excerpt holds only lines that decide a result, carries no internal name, is one range of the named file or marks its gaps with `[...]`, and is checked by script.
3. Checker. `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` may report a FAIL only inside a fenced block of the base page (one block, on page 10936) or on the name of an existing file (three names). The brief forbids editing the first and renaming the second. SUMMARY.md lists each one.
4. Environment. Each run has its own environment line. A page without a timing or memory claim gives the KSM state and says that nothing in the test depends on timing or memory accounting. The section is called Environment.
5. Security. The pages behind `sec` items (193, 198, 11350) give the attacker, what they control, the boundary, the precondition and what was shown in their lead. A page for a non-security item says why no boundary is crossed where a source says so.
6. Screenshots. A before and after pair is embedded when the result is something a user sees on the screen and the capture isolates it: pages 193, 196, 199, 10621, 10936, 11050 and 11356. Each image stands at full width with a one-line caption and short alt text. The pair on page xfce4-screensaver-popups leaves its two-column table.
7. Page 11352. The two dated banners become current-state prose with one sentence that keeps the retraction visible. The two records get separate sections.
8. Page 11369. The environment table becomes a list. A short overview replaces the summary table. Each of the four items has its own section with tables that are measured at 390 px.
9. Short pages. Each links only the pull requests, traces and records that exist (listed in `round-1/RESPONSES.md`).
10. Trailer. `Models used:` names the test model from the attribution record of 14 December, the text model and the critics of the text. Four pages and one part of a fifth say that the test model is not recorded. `Written with AI assistance.` is the last line.
