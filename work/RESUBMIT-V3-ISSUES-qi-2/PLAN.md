# PLAN: rewrite five open qubes-issues bodies to the 15/16 Dec standard

Problem: QubesOS/qubes-issues#11321, #11363, #11364, #11366 and #11368 are our open `[sec:mid]` issues. Each has an open PR of ours carrying the fix. Their bodies predate the 15 Dec rules. They narrate mechanism and code lines in the Brief summary, quote old Wine or nested-lab runs with long folds, end with the old bare `Written with AI assistance.`, and two titles still start with a component prefix. A judge edits each body in place.

## Options

A. Patch the old bodies in place: change the trailer and trim the folds, keep the text.
   Pro: smallest diff, and no risk to quoted text. Con: keeps the mechanism narration and stale runs (Wine, older PR versions, "Correction:" note in #11364). D2.9 says regenerate, don't append.

B. Regenerate each body from a fact list (FACTS.md), short, pointing to the open PR (chosen).
   The six template headings only. Brief summary opens with the four security grounds (D4.1), in plain words, no code names in sentence 1. Steps are pasteable and come from the published proof run. Expected and Actual are observations. Additional information has one cause permalink, the workaround, affected releases, the PR link and the proof page. It also has one fold with the decisive stock-run lines (D3.7, user 15 Dec "Decisive lines only").
   Pro: matches what maintainers asked: when a fix exists "the PR carries the explanation" and the issue stays short (ben, 12 Dec), and "concise" for the package maintainer (marmarek, 15 Dec). Con: loses older traces from the visible body. They stay on the tracker, and the fold links the proof page.

C. Reduce each issue to a two-sentence pointer to its PR.
   Pro: shortest. Con: a `sec` issue must state its grounds and the template headings must be filled (D3.2, D4.1). The PRs are still under review, and #21's design is changing, so the issue has to stand on its own as the problem report.

Maintainers' preference: B, an inference from the evidence. ben's 12 Dec steer: "sometimes an issue is better explained with a PR" (AGENTS.md 7d). Marmarek's 15 Dec steer: "target audience is maintainer of the package" (description skill, source M15). The examples are used for their structure. #11250 states the security effect and marks an untested step, #11298 gives the observed error, and #10819 links the symptom to a workaround.

## Per issue

- #11321: new title without the `qubesagent/firewall.py:` prefix, stating the symptom. Use the published bare-metal run of QubesOS/qubes-core-agent-linux#704 (stock 4.3.48). Don't use the nested-lab trace or the unpublished 14 Dec run of the held rework. No comments on the issue.
- #11363: title kept. Use the live Windows 11 run of QubesOS/qubes-core-agent-windows#20 in place of the Wine run. #20 is approved by omeg.
- #11364: title kept. Use the published stock run of QubesOS/qubes-core-agent-windows#21 (QWT 4.3.0-1, Windows 11 qube, bare-metal Qubes OS 4.3.2; `payload.bat` started Calculator and wrote the `whoami` marker). Keep the Expected sentence that Atrate quoted, word for word. omeg's 14 Dec review on QubesOS/qubes-core-agent-windows#21 changes the fix design, so the issue says nothing about the design and points to the PR. The Linux `.desktop` case is a related item (QubesOS/qubes-core-agent-linux#715), not a correction note.
- #11366: new title without the `split-gpg2:` component prefix, stating the symptom. Use the bare-metal run of QubesOS/qubes-app-linux-split-gpg2#43.
- #11368: title kept (set on 15 Dec). Use the 14 Dec bare-metal run of the revised QubesOS/qubes-gui-daemon#198.
- No new mentions on any issue (all are already open). Kinds stay `sec:mid` (confirmed by the 14-15 Dec kind and priority checks).

## Process

Bodies are written by prose_writer.py from FACTS.md and three human examples: #11250, #11298 and #10819, which use the same template, were filed by others and were answered by maintainers. Then up to three cut-only prose rounds with council.py, and style-check `--kind issue` on each body and title. Then one issue-edit queue item per issue.

Each body ends with one sentence: `Written with AI assistance: <what the AI did>, with nothing checked by hand.` No manual check is claimed. The per-step models go into the queue item's `models` field. Qubes OS release names R4.3 and the tested package version. Each queue item tells the judge to re-read the live title, body, edit history and comments before the PATCH and to hold on any change since the snapshot.

Decision (recorded after plan round 1, see round-1/RESPONSES.md): B, with the critic's accepted changes.
