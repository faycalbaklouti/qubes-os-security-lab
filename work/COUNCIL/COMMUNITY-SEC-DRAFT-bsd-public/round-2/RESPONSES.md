# Responses to council round 2 of COMMUNITY-SEC-DRAFT-bsd-public

Round 2 result: blocking (3 valid critiques; Gemini 4 Neon 2 blocking points, GPT 6.3 Astra and Gemini 4 Carbon none, both "ready after the non-blocking changes"; all three chose option 1). Changes in `CHANGES-public-round-2-to-3.diff` (issue and proof page). Author of the revision: Claude Opus 5.5.

## Gemini 4 Neon (blocks submission)

Blocking 1, the channel paragraph understates SECURITY.md (T7). Accepted. The linked lines name the "Report a vulnerability" button and say "Don't open a public issue", and the file names no other private contact. The paragraph now says all three: "SECURITY.md asks reporters to use GitHub's "Report a vulnerability" button and not to open a public issue. Private vulnerability reporting is off for this repository, so its Security tab has no such button. SECURITY.md names no other private contact." (The missing button was seen logged out on 15 Dec, and the API answered `{"enabled": false}` at 21:16 UTC; `DUPLICATE-SEARCH-20261215.md`.) Astra and Carbon asked for the same.

Blocking 2, "since the missing fixes are OpenBSD's published errata" covers the repository's own defects too (T7). Accepted. The reason now names only the vulnerabilities: "I decided to report this in public anyway, since OpenBSD's errata already describe the vulnerabilities themselves." The update-check default and the static programs are this repository's own gaps, and the sentence no longer calls them published. "No exploit" stays in the proof-link sentence ("which holds no exploit"), so the paragraph doesn't repeat it. A first version, "are published in OpenBSD's errata", drew an INFO S3 prompt (agentless passive) in this round's own sentence, so it is active now.

Non-blocking:
- Fold 1 and fold 2 introductions (S6, W11): declined, as in round 1. They list the exact commands a maintainer reruns, the output below carries a header per command, W11 sends identifiers to the folds, and the sentences passed round 9 unchanged.
- The recommendation "as the Linux agent does" leaves out disposables (T7): accepted. It now says "as the Linux agent does in app qubes, templates and net qubes", the scope the text gives for the Linux agent earlier and lines 30-39 show.
- The README-row sentence has an eight-word subject (S2): accepted, in the proof page's own wording: "The README lists OpenBSD as "8.0, errata up to 035". That holds for the drop 1 Xen kernel, which has all 26 kernel errata, but not for the base system of either drop."
- Proof page sync: accepted for `qubes-sysinit.sh` (its row now links lines 9-12, 30-39 and 66-82, like the issue). Declined for lines 14-16 against the fold's 14-17: the proof-page row cites the command and the two hash lines, and the fold shows the same three lines plus their `[rc=0]` line, so both ranges are right for what they show.
- Choice, option 1: the plan's choice.

## GPT 6.3 Astra (no blocking point)

- Title and `[sec:mid]`; opening and grounds; notification evidence; static programs; evidence placement; disclosure; repository precedent: kept, as the points say.
- Affected releases and severity, move the hashes and empty patch directories out of the Affected paragraph: declined. "Drop 2 ships the same libc, libz and libXpm as drop 1, byte for byte" is what makes both packages affected, so it stays with the versions; the sentence passed round 9 unchanged.
- Policy wording: accepted, together with Neon's blocking point 1.
- Errata inventory and kernel coverage: accepted in part. The README-row sentence is split as for Neon, in the proof page's words rather than "Neither base system includes all the userland fixes": the base lacks all nine userland errata, not only some.
- Update-check mechanism, reword the dom0 sentence and start a new paragraph at the boot-log observations: declined, wording only on sentences round 9 reviewed unchanged; the linked lines 1306-1309 show the condition.
- Update comparison: accepted in your words, "On drop 2 I checked for installed and available patches but didn't run the updater:". The drop 2 trace shows `syspatch -l` and `syspatch -c` and no updater run.
- Proposed remedies, "treats an absent `qubes-user-doas` key as enabled": declined, the same meaning as the round-9 wording "reads a missing `qubes-user-doas` service as on".
- Interim guidance, split and add "check that the update completes": declined, as in round 1; the failure right after boot was seen on drop 1 only and the proof page records it.
- Choice, option 1: the plan's choice.

## Gemini 4 Carbon (no blocking point)

- Scope and consolidation; body citations, table, remedies, folds and disclosure: kept, as the points say. Its proof-page sync point is done (`qubes-sysinit.sh` lines 30-39).
- Title, 77 characters before the tag: declined, as in round 1 (the point leaves it open if the two clauses are judged clearer).
- Severity sentence: kept, for the reason the point itself names: `.github/labels.yml` has no severity labels, so `[sec:mid]` is our convention and the sentence says it in words.
- Channel note: accepted, together with Neon's two blocking points.
- "The proof page linked below lists the lines of code." (T6): declined, as in round 1. Its subject is the proof page, not this text, and it tells the reader where the dom0 code behind the inference is.
- "The static programs should be built against the patched libraries." (S3): declined. The passive keeps the programs as the topic of the paragraph, which S3 allows, and naming one build recipe would claim which build makes them, which the text doesn't establish.
- Fold 1 introduction (W11, S6): declined, as for Neon.
- Choice, option 1: the plan's choice.
