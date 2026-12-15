# Responses to council round 1, RESUBMIT-ISSUES-qi-2-11351 (author: Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 2, Gemini 4 Neon 3, Claude Opus 5.5 1). Every point is answered; "accepted" changes are in the round-2 body.

## GPT 6.3 Astra

- B1 fold drops most of the evidence: accepted. The fold now holds the version lines (trace lines 3-11) and three complete runs: installed 4.3.18 (31-48), signed 4.3.20 (69-86) and the workaround (107-135). The test qube is renamed, the permalink stays, the two runs with patched builds stay in the linked trace.
- B2 scope of the workaround result: accepted. "With this setting and `qvm-start-daemon` starting the installed 4.3.18 daemon, the window stayed managed in all five tries."
- NB1 installed and testing packages: accepted, the release line says which is which.
- NB2 pronouns in "They tell the user ...": accepted. One sentence now: "... and could then draw a title bar that names another qube."
- NB3 precondition sentence, "default" twice: accepted. New precondition sentence (see Neon B1) and "The default Xfce desktop is affected."
- NB4 detached "Shown on ..." and the late manual-launch note: accepted. "I reproduced the covering on Qubes OS 4.3.2 in 5 of 5 tries with 4.3.18 and with 4.3.20, with the GUI daemon started by hand." The duplicate sentence under Additional information is gone.
- NB5 starting state of the steps: accepted. "Use an isolated test system and a throwaway qube without network", then the reproducer and the one command of its README.
- NB6 second acceptable outcome in Expected: accepted. "The qube name and the colored frame stay visible."
- NB7 thin-band sentence: accepted, "At the top, only a thin band in the color of the qube stays visible."
- NB8 result lines with paths and hashes: accepted. They left the visible text; the screenshots show the effect and the lines are in the fold.
- NB9 "It has the cause and a second run": accepted. "Its test compares `main` with the fix, with `qvm-start-daemon` starting the GUI daemon."
- NB10 headings, tag, title: no change needed; the prefix warning is in the lane notes.
- NB11 model assignments: the attribution entry is now a council input (attribution-11351.json).

## Gemini 4 Neon

- B1 precondition overstated: accepted. "In the test, a program running as root in the qube replaced the GUI agent, and I didn't test an application behind the stock agent."
- B2 fold introduction and the unexplained "five runs": accepted. The note inside the fold says "three of its five runs. The other two runs test patched builds."
- B3 six-sentence summary, pronouns, split caveat: accepted. Three sentences on the grounds, two on what was reproduced; the manual start and the versions are named there.
- NB1 link fragment, lead-in, commit: accepted. The link sits in a sentence and uses commit d99ad3f, the commit of the trace and the screenshots.
- NB2 one noun for two configure messages: accepted, "two configure messages".
- NB3 long subject: accepted (as GPT NB7).
- NB4 British spelling: accepted, "colored" and "color".
- NB5 alt texts: accepted, shorter and without the comma splice; the line above the table names the version.
- NB6 "It" and "it": accepted, the sentence is rewritten.
- NB7 workaround scope: accepted (as GPT B2).
- NB8 possessive on dom0 in the fold summary: accepted, "on the dom0 screen".

## Claude Opus 5.5

- B1 "finding by Gemini 4 Carbon" is not in the record: rejected, with the record. The file the lane brief names is /srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json on the lab host, as extended by the DEEP-ATTRIB pass (14 Dec 15:40 UTC). Its entry for this issue has finding = Gemini 4 Carbon (session "Deep audit h03 gui-daemon C & X11", internal ID H03-02, inherited from QubesOS/qubes-gui-daemon#193, which closes this issue) and the line "finding by Gemini 4 Carbon, verification by Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, ...". The copy under the aws2 work folder predates that pass. The entry is now a council input (attribution-11351.json).
- NB1 the PR doesn't explain the cause: accepted, the body no longer says it does.
- NB2 "colored": accepted.
- NB3 QSB-128: accepted. QSB-128 names qubes-gui-daemon 4.3.20 as the fixed version, and run 3 used 4.3.20: "4.3.20 has the fix for QSB-128 and is still affected."
- NB4 "They": accepted (as GPT NB2).
- NB5 precondition sentence: accepted in substance, with the wording of Neon B1.
- NB6 thin-band subject: accepted.
- NB7 steps can't be pasted: accepted. "Build the program and run the dom0 script as section 2 of its README says." The message order stays, as the critic asks.
- NB8 three limitations: accepted. The grounds keep what was not shown (no fake title bar, no application behind the stock agent); Additional information has one limitation (only the default Xfce desktop); the manual start is part of the reproduction sentence.
- NB9 fold without release and package lines: accepted, trace lines 3-11 open the fold.
- NB10 length: no cut beyond these merges, as the critic says.
- NB11 checked facts: no answer needed. The fold is now lines 3-11, 31-48, 69-86 and 107-135.
