# Clarity judgement: QubesOS/qubes-mgmt-salt-dom0-qvm#43 (judge JQ-EXP-U17-ver)

What a maintainer needs first: a dry run (state.single ... test=True) of qvm.prefs or qvm.devices changes the qube anyway. The lead now says exactly that in two sentences, with the command.
Second question they'll ask: does this close #9279? The issue uses a direct module call, which the repo documents as not supporting test mode. The planned text buried this in a "note" and still said "Fixes", so the issue's own steps would keep failing after a merge. The body now says "Related to", explains why in one paragraph, and asks the direct-call design question instead of guessing.
Decisive evidence in the visible text: a 4-row table (stock vs patched for the three dry runs, plus the live-apply regression). The full before and after traces stay in two folds, one per run, verbatim, matching the linked raw logs.
Removed from the prose: KSM/L0 lab jargon and the internal build tag. The detach note now gives the reason anyone can check in the code.
Kept: the untested detach path, the 4.3-only live run with the main/release4.3 parity statement, the clean cherry-pick, the proof link, and "Written with AI assistance." last.
