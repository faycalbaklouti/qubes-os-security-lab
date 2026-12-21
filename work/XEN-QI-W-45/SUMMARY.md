# XEN-QI-W-45 summary

Queued `R/JUDGE-QUEUE/items/XEN-QI-45-issue.json` (R = /srv/qubes-lab/runs/completion-20261212): a new issue on QubesOS/qubes-issues titled "Qube that provides a block device can crash the qube using it [bug:low]", Minor bug report (Markdown template), `"priority": "security"` as the brief asks, no @ben-grande mention.

The issue reports that a compromised qube which provides a block device (for example sys-usb with a USB drive) can make the Linux kernel of the qube using that disk hit a `BUG` and panic, after the user attached a disk from it. The text says plainly that no security impact was demonstrated, following FACTS.md, which changed the plan's sec:low to bug:low.

## Files

| File | sha256 |
|---|---|
| R/XEN-QI-W-45/planned/body.md (the text to post) | baf419f5bb1183116f0c9371ba7606fbc7d2a2e0fda7fcd223aa687ac88d3061 |
| R/XEN-QI-W-45/FACTS.md (identical to R/XEN-QI-PRIO-20261221/FACTS-45.final.md) | 2b84467576cce393e6e2f00861e907e156b7ccb121c5e04f8088759ae1ca2ea7 |
| R/XEN-QI-W-45/title.txt (the judge's title, unchanged) | a4e55aae0d77b2dc0d4479c40b35e51e7bf1c861ba1cd428ee21e8852e0ef9ce |
| R/COUNCIL/XEN-QI-45-issue/round-1/RESPONSES.md | 8490776a8d1c268bc359b5ebd01529d8d66e87015372923c862811c652225c00 |

Also on the lab host: PLAN.md, NOTES.md, checks/style-issue.txt, drafts/ (the writer's draft, the round 1 input, the writer's prompt and model record) and the whole council round under R/COUNCIL/XEN-QI-45-issue/round-1/.

## Steps

1. FACTS.md copied unchanged and checked by hash. Skills loaded again after the restart (NOTES.md has the line).
2. Duplicate check in our own records: not a duplicate (below).
3. PLAN.md: options A to C, the maintainers' preference with evidence, choice A (full six-heading report).
4. prose_writer.py wrote the draft in a clean context (17 s, exit 0).
5. Before the council I fixed five places to match FACTS.md or the brief, each listed in NOTES.md. The release line no longer says both paths ran on the shipped kernel (the judge had removed that claim). Expected no longer says the device "fails". Actual now has the two verbatim BUG lines. Additional information has the upstream refs and says that the RFC didn't go to the Xen security team. One sentence of the summary moved into the brief's order. After the style pre-check I also dropped the backticks around sys-usb.
6. Council round 1, on the body and the title: clean. 12 body cuts were accepted and nothing was restored, so body.md is the round's cut-body.md byte for byte. The title rewording was rejected: it keeps 12 words, and the brief keeps the judge's title unless a word is cut. Every point is answered in RESPONSES.md.
7. Final style check: 0 failures, 2 warnings (below).
8. Files copied to the lab host with matching hashes, then the item queued.

## Style check

`style-check --kind issue --repo QubesOS/qubes-issues --title "Qube that provides a block device can crash the qube using it [bug:low]" body.md`: 0 failures, 2 warnings.

- W11 on the release line: it keeps the three R4.3 kernel package versions, because FACTS.md lists all three as affected and maintainers ask for the package version on that line.
- W11 on the Steps sentence: it names the commands the proof runs, which the brief asks for under Steps in place of exploit steps.

## Duplicate check

Not a duplicate (details in NOTES.md). Tracker docs/submissions.md (04:05Z) has only our closed #11329 bundle, which FACTS.md rules narrower than this item, and unrelated block-device items. GITHUB-SNAPSHOT (08:44:38Z) has no title about blkfront. JUDGE-QUEUE had no XEN-QI-45 item in any folder, and the five items that match "blkfront" are about the Windows block-device leak (#11420) or are two network-driver mails. There was no web search, because the brief rules it out. FACTS.md records the judge's qubes-issues search, which found #11329 and the unrelated #9293.

## Models per step (from this lane's transcript, out.jsonl)

| Step | Model |
|---|---|
| Finding, tests, RFC patches | earlier audit lanes (their own records; FACTS.md gives the evidence, not their models) |
| Facts, kind, priority, title | priority judge XEN-QI-PRIO-20261221 (its own record) |
| Text draft | anthropic/claude-opus-5-5 (prose_writer.py clean-context writer, MODEL.txt `claude-opus-5-5`; the writer gate was up on Opus 5.5 because Fable 5.2 is unavailable) |
| Duplicate check, plan, fact fixes before round 1, responses, style check, copies, queue item, this summary | anthropic/claude-opus-5-5 (this lane) |
| Council round 1, cut and reader, body and title | openai/gpt-6.3-astra |

Every assistant turn in this lane's transcript is anthropic/claude-opus-5-5. The provider declined the first attempt once, at 08:50:20Z, with a cyber-safeguard flag; the refusal fallback ran the turn again on the same model, and no other model answered any part of the lane.

The body's disclosure line is "Written with AI assistance: AI ran the tests and wrote the RFC patches, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it."

## For the judge

- The kind is bug, but the user's request of 21 Dec asks for a qubes-issues issue for every verified unpatched Xen problem, so the 14 Dec stop on non-security submissions doesn't hold this item (brief).
- This lane read only FACTS.md: no proof pages, logs, sources, other lanes or issues. Please check the facts and the proof link against the proof page.
- The proof link is written out under Steps; there is no PROOF_URL placeholder.
- The xen-devel refs (msg00904 to msg00906) stay as text, because FACTS.md gives no URL.
- D4.2 names a `DoS:` title prefix for reports about denial of service only. The brief keeps the judge's title without a prefix, so that choice is yours.
- body.md keeps one trailing space after "#11329, which I closed." because it is the council's cut text byte for byte. It doesn't render.

STATUS: done: new-issue item queued
