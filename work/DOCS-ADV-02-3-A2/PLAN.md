# Plan: rewrite advisories 46 to 65 and the index of the outside-threat-model folder

Repository: faycalbaklouti/qubes-os-security-lab (our own public tracker). Files: the 20 pages `advisories/02-outside-threat-model-worth-fixing/46-*.md` to `65-*.md` and that folder's `README.md`. Writer: Claude Opus 5.5 (this session runs on it). Base: tracker `main` at `ad086bfd19df` (18 Dec 2026 00:13 UTC).

## Problem

The pages hold the right facts in the wrong shape. Reasons for placement, model names and review tallies sit in 1,000-character table cells. Seven pages have tables wider than the desktop view, and every page fails the style checker (model names in prose, bold-label lists, dashes, no closing model line). The reader can't find what breaks, who is affected and what to do without reading the whole page.

## Options

A. Light edit: fix only what the checker fails. Least risk to facts, but the first screen stays unreadable.

B. The layout of pages 01 to 23, published on 16 Dec (`b91e78a5`), with a middle shaped by each page. This is the option chosen.

C. One page per finding. Ruled out: files may not be renamed, moved or deleted.

## Option B in detail

- Title: the effect as a user meets it, with the component names kept so searches still find the page.
- Lead, one or two sentences: what breaks, who is affected, what to do. No file or function name in sentence 1.
- Placement paragraph, built from the page's own evidence, never from a template. "Not a security vulnerability under the Qubes OS threat model" only with a ground the project uses itself: denial of service only, effect inside one qube, input only dom0 controls, code Qubes OS doesn't ship. Opt-in status, rarity and "community project" lower the priority, never the kind. Where a page holds a real security bug (53, 55, 58, 59, 62, 64 and single findings elsewhere), it says so with the four grounds (attacker, what they control, boundary, precondition, what was shown) and why the page is in this folder. It doesn't predict a bulletin. SUMMARY.md lists each page where the brief's sentence would have been false.
- A two-column status table that fits a 390 px phone: rating on this tracker's scale, threat model, how it was shown, upstream (dated), fix, workaround.
- Then, only where the page has content for it: What to do (self-check and workaround), Who is affected, one numbered section per finding (short plain paragraphs, identifiers kept to two per sentence, exact names and paths in a fold), Fix and upstream state, Corrections, Review records, and the closing `Models used:` line.
- Verbatim traces, logs and commands stay byte for byte. Long ones move into `<details>` with a summary that says what they show. The build script copies them from the base file by line range, so they can't drift.
- Corrections: refuted, retracted and downgraded claims stay visible in one section, written as the current state ("The earlier claim that X is wrong: Y."). Stale upstream states are simply replaced with the current state and its date, with the source in SUMMARY.md.
- Model names only in the closing `Models used:` line and in folds that link review files. Review rounds, PASS tallies and internal folder names move out of the visible text. Audit IDs and internal names leave the pages where the checker fails them, and SUMMARY.md lists them.
- Qubes terms in prose: app qube, template, disposable, net qube, standalone, interface qube. Class names and quoted output stay as they are.
- Anchors: no link from outside the page reaches pages 46 to 65 except three headings of 49 and "Refuted and downgraded claims" of 62, and the folder README's "Closest official Qubes bulletins for reports in this folder". These keep their anchors. The upstream posts in the GitHub snapshot of 17 Dec 23:22 UTC link none of them. In-page links follow renamed headings.
- README: an index, not a second copy of the pages. One scope paragraph that tells hardening apart from the few security bugs in optional or sibling software. One short row per page (link, effect, how it was shown, fix state), most important first. The bulletin table keeps its anchor. The per-report detail moves to the pages, which already carry it.

## Lessons from the predecessor's council (DOCS-ADV-02-3, rounds 1 to 3, 15 Dec)

Its critics blocked on these, and the rewrite has to get them right from the source pages: 50 (only the two-argument detach helper fails, the usual `qvm-usb detach` doesn't); 49 (wrong tags only on disposables with non-default audio or GUI settings); 55 (the tested Wyng revision, not the branch tip, which has a maintainer fix); 56 (one of the nine "refuted" claims, the logger race, was later confirmed under bash); 57 (`proto=` limits the bypass to that protocol; the patch paths); 58 (Ed25519, the GnuPG 2.4 default, is not affected); 60 (the disk-fill time is calculated, the stall is measured in a harness); 61 (grant exhaustion was calculated, not run); 62 (patch 39 withdrawn, 41 not tested); 63 (the gap is in ISO builds and systems installed from them; later `qvm-template` installs verify); and README rows that paired an effect with another finding's evidence.

## Checks per page

`factcheck.py` (every code block and link target of the old page is in the new one; numbers and code spans listed for review), `render_md.py --check` with no error, phone width viewed, `style-check --kind issue` with no FAIL, and every upstream state matched against `docs/submissions.md` (17 Dec 22:01 UTC), `advisories/UPSTREAM-STATUS.md` (17 Dec 23:05 UTC) and the GitHub snapshot (17 Dec 23:22 UTC).

## Council

Prose rounds with `council.py --kind prose`, one critic of another family per round, at most three rounds. The 21 files go in as separate artifacts: the combined diff is about a megabyte, and a whole-folder docs round already timed out on all critics (DOCS-PAGES-R4-1, round 4). The predecessor's plan round and its two prose rounds answered the plan questions, so no separate plan round is spent.

## Which option maintainers and the owner would prefer

B. The owner asked for "better prose and visual design for clarity of the rendered markdown" and accepted this layout for pages 01 to 23 (`b91e78a5`). Qubes security bulletins put user action, impact and affected systems before technical detail (`security-writing.md`). unman asked for "the user facing material at the head" ([qubes-posts#146](https://github.com/QubesOS/qubes-posts/pull/146)). Qubes doc reviewers replace tables that break on a phone ([qubes-doc#1589](https://github.com/QubesOS/qubes-doc/pull/1589), [qubes-doc#1677](https://github.com/QubesOS/qubes-doc/pull/1677)).

## Decision

B, as above.
