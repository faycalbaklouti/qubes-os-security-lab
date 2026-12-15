# DOCS-PROOFS-07, round 1 (plan): responses

All three critics chose option B with changes. Every point is answered below. "Accepted" names the change. "Rejected" gives the reason and its evidence. The revised decisions are recorded at the end of `PLAN.md`.

## GPT 6.3 Astra

Blocking:

1. Recorded blocks and the checker. Accepted in part. Nothing I add carries an internal name: an added excerpt is chosen without one, or the value is stated in words and the excerpt file in the folder is linked. `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` must then report no FAIL except in two classes that the brief itself fixes. The first is a fenced block of the base page that holds a recorded qube name (one block, on page 10936): the brief says "you may fold or move a block, never edit its inside" and "verbatim blocks are exempt; say so where the checker flags one". The second is the name of an existing file that happens to match the lab-name pattern (`e2e-unlocked-stacking.log`, `scripts/e2e-10465-unlocked-stacking.sh`, `e2e-fw-partA.log`): the brief says "Don't rename, move or delete files". SUMMARY.md lists each such finding with its line.
2. Environment per run. Accepted. Each run gets its own environment line (physical hardware, Qubes OS inside QEMU/KVM, a container, network namespaces), with the KSM state and the package check where the base page records them. The grant-cap page separates its live run from its container run. The four short pages say that they are container or unit-test runs and link the live run separately.
3. Excerpt and link checks. Accepted. An added excerpt is one contiguous range of the named file, or it marks each gap with `[...]`. A script checks the lines and their order against that file. I check the build named in the label against the section header of the log. Every new relative link must resolve at the base commit, and every new external link is fetched once.
4. Final gate. Accepted in part. After the last revision all mechanical checks run again on the final files, and SUMMARY.md records the SHA-256 of `docs.patch` and the tree id. The last council round judges that exact patch. Rejected: a `--kind shape` round. The council skill reserves it for code ("For a patch, the last round is `--kind shape`"), and this change has no code.

Non-blocking:

- Scope and size. Accepted: paths and evidence files don't change, SUMMARY.md groups the pages by proof type, and the correction ledger and exception lists stay outside the pages.
- Title, lead, section order. Accepted: the lead says what happened, where it ran and what the comparison showed, if one was tested. Sections appear only where they help.
- Status lines. Accepted, see Opus 1.
- References for the corrections. Accepted: SUMMARY.md gives the source and the compared revisions for each one. The 11348 page links the merge without implying that this run tested the fix, and no page infers release availability from a merge.
- Wording for 11354 and 11050. Accepted as proposed.
- Grant-cap page. Accepted: it says that the live run did not use up the table and showed no effect on other services. The calculation sits outside the measured results. The four pages without a pull request link the tracker page that records the decision and don't suggest an upstream rejection.
- Narrow tables. Accepted, see Gemini 3.
- Exact output. Accepted: only output that decides the result and that the table can't hold. The existing excerpt files are linked.
- Paired columns. Accepted: builds are compared only when both ran the same test.
- Roles, glossary, spelling. Accepted. The sentence about the naming prefix is dropped. KSM is written out on first use. "Not checked" stays distinct from "outdated".
- Screenshots. Accepted, see Gemini 5.
- Disclosure. Accepted, see Opus 2.
- Wording of the preservation checks. Accepted: each result is compared with its source and each correction is recorded.

## Claude Opus 5.5

Blocking:

1. One read for the states. Accepted, with a narrower claim. A page states only what doesn't go stale: a merge or a closure as a dated event, or "no pull request had been opened when checked on <date>". An open item is linked without a state. The merge of QubesOS/qubes-core-admin#1005 comes from the GitHub API. A final read just before the patch is built checks that no linked item has been merged or closed since (the hourly snapshot for our own items, the API for the five issues that other people reported).
2. Models from the session records. Accepted. The attribution record of 14 December (`RESUBMIT-ATTRIB/attribution.json`, which counts the assistant messages of each session by model) names the model for the test runs behind 21 of the 26 pages: Claude Opus 5.5 for 20 of them, and Gemini 4 Neon for page 11369. The two issue-fix lanes say the same in their own summaries. Four pages (mapnotify, both tray-icon pages, grant cap) and the second record on page 11352 come from three lanes with no session record and no statement, so their line says that the test model is not recorded. `notes/MODELS.md` has the table.

Non-blocking:

- A list per case instead of a table plus a block. Accepted as a per-case layout: each case gets a short heading and a two-column table (build, what happened). The prototype measures 324 px at a 390 px viewport, and each output stays beside its build.
- Fenced blocks may scroll, excerpts stay short. Accepted.
- Link the existing excerpt files. Accepted.
- Globs and link checks. Accepted: a glob stays as text next to a link to the folder, and the link check covers every new link.
- Grant cap as denial of service only. Accepted.
- Internal words. Accepted for "lane", "judge" and "lab". Rejected for boot ids: the brief says to keep every fact, and a boot id lets a reader match a log to a boot. They move out of the lead into the environment list.
- Title and lead. Accepted: sentence 1 names the visible effect without an identifier.
- Lead length. Accepted: at most three sentences before the status line, one proposition each, no semicolon. KSM and versions sit under Environment.
- Captions and alt text. Accepted.
- One commit per page. Rejected: the brief defines the deliverable as one `docs.patch` made with `git diff`. SUMMARY.md lists the changes per page.
- Byte counts. Rejected: the brief says to keep every number. They stay in the file list.
- 11354. Accepted.

## Gemini 4 Neon

Blocking:

1. No log block after every table. Accepted, see GPT 1 and the non-blocking point on exact output.
2. KSM and the other checker classes. Accepted. A page without a timing or memory claim states the KSM state and then says that nothing in the test depends on timing or memory accounting, which meets both the workspace rule and the checker. The `/srv/qubes-lab` sentence on the four short pages is reworded. The provider is named in words and the host alias is gone. The outer kernel string on page 11354 leaves the prose, and the page points to the log line that holds it. The X server version on the tray-icon page gets the word "version" in front. "three-arm" is reworded. Bold-label lists go. The checker runs with `--repo faycalbaklouti/qubes-os-security-lab`. The three file names and the one command block are handled as in GPT 1.
3. Fallback layout and the 390 px check. Accepted: per-case headings with a two-column table, or a plain list, never bold labels. `notes/measure_tables.py` loads each rendered page at 390 and 1280 px and fails on any table whose scroll width exceeds its client width, on page overflow and on a broken image.
4. Security grounds and page 11352. Accepted. The pages behind `sec` items (193, 198, 11350) say in their lead who the attacker is, what they control, which boundary is crossed, the precondition and what was shown. A page for a non-security item says why no boundary is crossed where the base page, the pull request or the tracker says so (191: only a dom0 user passes the option; 11352: stopping the service takes root in the firewall qube; grant cap: denial of service only, and not shown; mapnotify: no security impact demonstrated). On 11352 the two dated banners become current-state prose. One sentence keeps the retraction visible, as the owner's rule on retractions asks. The two records get separate sections with their own environment and files.
5. Screenshots. Accepted. Page 11050 joins the list. The criterion: a pair is embedded when the result is something a user sees on the screen and the capture isolates it. Pages 191 and 197 stay out because abort messages and interrupt counts carry their result. Every pair is stacked at full width with a one-line caption and short alt text, including the pair that page xfce4-screensaver-popups holds in a two-column table today.
6. Status lines, corrections, cross-links. Accepted. States as in Opus 1. Page 11354 keeps the limits of its own run and links the other record. The short pages link only what exists: 11371 to #1014 and trace 41; 11372 to #1015 and traces 09 and 41; 11373 to #1016, #253 and trace 66 parts 4 and 5; 11374 to #1017, with no live trace of its own; 11375 and 11376 to #710, #711 and trace 66 parts 2 and 3. Page 11352 joins the pages without a pull request. The listed companion records are cross-linked.
7. Page 11369. Accepted. The environment table becomes a list with one item per environment, where QEMU flags and boot ids wrap. The summary table becomes a short overview, and each item section holds its own numbers. The Item 4 table keeps configuration, clock difference and accuracy, and its log files are linked below it. The overhead table is split by kind of measurement. Each new table is measured at 390 px, and a list replaces any that doesn't fit.
8. Trailer. Accepted, see Opus 2. The line names the test model, the text model and the critics that gave valid critiques of the text.

Non-blocking: all accepted. Sentence 1 of each lead has no code span. Titles are sentence case and carry no tag. The section is called Environment. Xen objects keep "domain" and class names stay in code font. The prose rounds get before and after screenshots as context. The exception list uses fixed categories (test qube name, internal path, host alias, legacy term). The wording faults of the plan are noted and kept out of the pages.
