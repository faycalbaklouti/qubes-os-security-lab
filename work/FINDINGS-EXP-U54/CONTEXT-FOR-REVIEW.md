# Context for the review of the OpenBSD template pages (round 6)

## What you are judging

Thirteen new Markdown pages for our own public audit tracker, `faycalbaklouti/qubes-os-security-lab`. They are tracker documents, not a pull request or an issue for another project, and nothing in them is sent to the audited project.

- `docs-pages.patch`: the thirteen pages only. This is the text to judge.
- `docs.patch`: the same pages plus the 58 log and script files that go into the tracker with them. Use it to check every claim, number and quoted line.
- `PLAN.md`: the decisions behind the pages and the options that were weighed. Decision 8 covers tester drop 2.
- `REDO-NOTES.md`: which points of the earlier rounds 3 and 4 were applied, and why those rounds are replaced by this one.
- `SOURCE-EXCERPTS.md`: the lines of the project's source at the drop 2 commit behind two drop 2 claims that the logs show only in part.
- `RESPONSES-round-5.md`: the answer to every point of round 5, with the log lines behind each fix.

The pages are one advisory (`advisories/04-community-projects/01-MEDIUM-...md`), the README of that new folder, one audit notes page (`docs/audits/openbsd-drop1-2026-12-14.md`), nine proof READMEs for drop 1 and one proof README for drop 2.

## Why this round replaces rounds 3 and 4

Rounds 3 and 4 judged text that Claude Opus 5.5 wrote on 15 December between 03:09 and 04:03 UTC, while Claude Fable 5.2 was down. Under the writing rules of that time that text had to be redone. Claude Fable 5.1 redid the drop 2 check, the drop 2 page and the advisory. Claude Opus 5.5 redid the rest through the writer gate, which the writer rule of 15 December allows while Fable 5.2 is constrained. Round 4 never finished. The session that prepared round 5 ended on provider errors before the round started, so this round is its first run.

## Round 5 and what changed since

Round 5 had two valid critiques, GPT 6.3 Astra and Gemini 4 Neon, with 14 blocking points between them. Gemini 4 Carbon timed out with an empty answer. Every point is answered in `RESPONSES-round-5.md`, and the pages were revised as it says. Because Carbon has never returned a valid critique, the `Models used:` lines no longer name it. One log line also changed: line 78 of the two copies of the bare-metal log named the test template's desktop file as `_obsd_dtest`, an encoding of another qube name, while the same line names its directory `openbsd-8`. It now reads `_openbsd_d8`, the encoding of `openbsd-8`, as in the first run's install log.

## Changes made before round 5

The author (Claude Opus 5.5, through the writer gate) made these edits after reading every page against the logs, the source and the results of the separate drop 2 audit lanes:

1. Advisory, second paragraph: "none of the 35 patches" became "none of the 35 patches installed", because the same paragraph says that the Xen kernel is built to errata level 035 by its build record.
2. Advisory, Verify: the count of `35 or more` was the drop 1 result. The text now makes the second command (no outstanding patch, exit code 0) the deciding one, gives 35 as the drop 1 count, and says that the count for drop 2 after an update is not known.
3. Drop 2 page row 3, SSH page drop 2 section, audit notes drop 2 row 3: these said "unchanged" for the inbound exposure. The drop 2 network setup script, which every qube starts, now loads rules that drop inbound IPv6 on the uplink when dom0 gives the qube no IPv6 address (`SOURCE-EXCERPTS.md` section 1). The rows now say "changed in part", keep that inbound IPv4 still passes, and say that the script was read and not run. The drop 2 page got one line in its list of source changes with the two permalinks.
4. Drop 2 page row 5: the default for user calls through `doas` now names its limit to app qubes, as the release notes line in the log says (`SOURCE-EXCERPTS.md` section 2).

`git diff --shortstat` before round 5 and before round 6: 71 files changed, 9277 insertions.

## What the pages must contain

The publishing brief fixes these parts:

- Advisory: the four security grounds first (attacker and what they control, boundary, precondition, what was shown), then impact in plain words, an "Am I affected?" check, the workaround, the verify command, and the fix state.
- Proof README: what was shown first, the setup with versions and whether KSM was on, how to reproduce, the observation, what was not tested, and the logs and scripts beside it.
- Audit notes: what was audited, how, a table of every finding with verdict, tag and where it went, and what was checked and found clean. Where the second run corrected the first, the second run's verdict wins and the page says so.
- Every page ends with a `Models used:` line, and model names appear nowhere else.
- No lab host names, IP addresses of lab hosts, instance IDs or internal lane names. Qube names are role names.
- No existing index page is edited, so no other tracker page links these pages yet.

## Which norms apply

These pages are closer to documentation and advisories than to a PR description, so the size and shape norms for PR bodies don't apply. These do: the D0 word, sentence and text checks of `qubes-description-quality`; its D4 and `SECURITY-WRITING.md` for the security grounds and severity wording; scope (T7), so that each claim stays within its evidence and an inference carries "probably" and its reason; the claim bar; and no exploit recipe beyond what a reader needs to check a claim.

## What was checked mechanically

- `style-check --kind issue` on each page: no FAIL. The remaining WARNs are S6 on the `Models used:` lines, which is the required disclosure form, and W11 on two lines of the drop 2 page that name the subdirectories its first script deletes and the log tokens a reader must look for.
- `render_md.py --check`: no error on any page. Its warnings concern long Markdown link sources in table cells and three long table rows.
- A scan of all 71 files against the real addresses of the lab hosts and this workstation, the host names, instance IDs, lane names and internal paths: no match.
- `docs.patch` applies with `git apply --check` to the tracker head `9f1cb76a`.
- The project's state on 15 December 2026 at 14:25 UTC: `main` and the tag `openbsd-drop2` at `7824c4da`, no issue and no pull request, private vulnerability reporting off.

## Points kept as they are

- The tag `sec:mid` came with the brief from the priority judge, and this lane does not re-rate it.
- The logs keep the lock and log paths of the test hosts, because the brief limits the scrubbing of evidence to host names, IP addresses, instance IDs and lane names.
- Separate lanes audited drop 2 live after these pages were drafted. Their logs are not published yet, so the pages keep their own image and source evidence for drop 2 and claim nothing from those runs.

## What to look for

1. Any sentence that claims more than the logs or the cited source show, or states an inference as an observation. The drop 2 lines need the most care: they rest on the image or the source, never on a run.
2. Any number, hash, time or quoted line that does not match the logs.
3. Whether the advisory states its four grounds from evidence for both drops, and whether any `bug` page makes a security claim.
4. Anything a tester or the project's maintainer would misread, and anything that repeats or distracts.
