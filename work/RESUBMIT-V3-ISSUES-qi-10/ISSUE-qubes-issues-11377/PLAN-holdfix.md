# Plan: answer the pre-judge hold on QubesOS/qubes-issues#11377 (16 Dec 2026)

Author: anthropic/claude-opus-5-5 (this session; the writer gate picked Opus 5.5 because Fable is constrained).

## Problem
The body's proof link and the decisive-lines fold come from a run made by an earlier lane whose transcript is lost, so nobody can show which model wrote that proof README or ran those steps. The hold asks for a proof page written and run in a session that has a transcript.

## Options
A. Re-run the issue's four steps exactly as written on a stock Qubes OS 4.3.2 system in this session. Write a new proof folder (runner, steps, logs, README) here. Re-cut the fold from the new run's lines and repoint the body's proof link. Change nothing else in the body.
B. Drop the steps proof folder. Point the body's proof link at the published #261 bare-metal record, and re-cut the fold from its stock-agent column. That record ran under other qube names and a different service name (`test.L3Count`), so the quoted lines would not match the steps the issue tells people to paste.
C. Keep the old folder and only state in the item that its authorship is unknown. The hold says this isn't enough.

## Trade-offs
- A: the fold and the proof page then match the pasted steps word for word, on bare metal with KSM off, and the record has a transcript. The cost is one lab run, plus one prose round because the quoted process IDs change.
- B: no lab run is needed, but the fold no longer matches the steps. A maintainer who pastes the steps sees other names than the fold shows.
- C: doesn't answer the hold.

## Maintainers' preference (evidence)
- The user's 15 Dec rule ("Decisive lines only"): the fold shows the few lines of the observed run, and the full logs stay on the proof page. Those lines should come from the run of the very steps shown.
- marmarek on qubes-devel asked for issues that are easy to verify; steps that reproduce the quoted output exactly serve that.

## Choice
A. Run on a bare-metal Qubes OS 4.3.2 lab (KSM off, stock qubes-core-qrexec 4.3.15), with no setup line, because qubes start normally there. Then:
- update FACTS.md with the new decisive lines;
- regenerate body.md with prose_writer.py from FACTS.md (same examples);
- run one cut-only prose round (council.py --kind prose, round 5);
- apply the cuts, restoring only a required fact;
- style-check, and repoint PROOF_URL at the new proof-for-publish folder.

The title and tag stay as they are. The "Scope" sentence (dom0-to-qube commands of 5 KB to 60 KB work) stays, and the new proof README links the #261 page that shows it.
