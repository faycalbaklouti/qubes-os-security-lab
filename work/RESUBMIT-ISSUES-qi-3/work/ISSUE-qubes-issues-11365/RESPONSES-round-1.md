# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11365

Revision after this round: Claude Fable 5.2 (most edits, the new title, the workaround run), Claude Opus 5.5 (refusal fallback for Fable in the turn that wrote this file: the first Expected sentence, the model line, the workaround section of the proof README, and this file).

G = openai/gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1, the steps assume `sys-firewall`. Fixed: "In dom0, with `sys-firewall` as the default net qube and 10.137.0.233 unused:". The run log in the fold shows `qvm-prefs ip-orig netvm` printing `sys-firewall`; the steps keep only the actions.
- G-B2, saved rules mixed up with the rules the net qube holds. Fixed. Brief summary now: "The net qube holds only one set of firewall rules for two running qubes that have the same manually set IP. The rules written last replace the others there, while `qvm-firewall` still lists the rules of each qube. A clone keeps the manually set IP of its original, so this happens when a qube and its clone run at the same time."
- G-B3, "a path that holds only the IP address" and "the qube started last wins". Fixed with the critic's wording: "qubesd stores firewall rules in the QubesDB of the net qube by IP address ([code at v4.3.53](...net.py#L506-L525)). Starting the second qube replaces the rules at that address."
- N-B1, "finding by unknown". Fixed: "finding by a model not recorded" (attribution.json has no model for the finding).
- N-B2 and O-B1, a title written by Gemini 4 Carbon stays live. Fixed: Claude Fable 5.2 wrote a new title, "Qubes with the same manually set IP overwrite each other's firewall rules [bug:low]". It keeps the tag, uses "manually set IP" as unman asked, and drops "NetVM". The model line says "title by Claude Fable 5.2". The brief allows title changes only with a kind change, while AGENTS.md says submitted text a Gemini model wrote gets a Fable or Opus rewrite before it goes out. So the queue item carries the title as a separate key with this reason, and the judge can drop it without touching the body.

## Non-blocking

- G-NB1, no title change authorized. Answered under N-B2: the new title is a separate, droppable key; tag, template and `P: minor` stay as they are.
- G-NB2, keep `[bug:low]` and no security claim. Kept. Additional information says "The user sets both addresses in dom0." and makes no security claim.
- G-NB3, show the first `qubesdb-read`. Fixed: step 1 now ends with the read, and Actual behavior says "The first read prints `action=drop`. After the clone starts, the second read prints `action=accept`".
- G-NB4, "Two qubes may share an address..." is too broad. Fixed: "The clone should start once the original stops", with links to marmarek's and unman's comments.
- G-NB5, keep the short Actual section. Kept.
- G-NB6, the pings sentence. Fixed: "In a separate test without the fix, three pings from the first qube left the net qube while both qubes ran (QubesOS/qubes-core-admin#1011)." (#1011's stock run: "echo requests leaving test-fws: 3").
- G-NB7, the fold introduction. Fixed: "[Test record](PROOF_URL). The fold is its run log. The five settings after `qvm-create` are specific to my virtual test machine."
- G-NB8, quoted text. No change needed: unman quoted only the term "static IP", which the body doesn't use.
- G-NB9, model line. Fixed (see N-B1). The S6 WARN on it stays: the rule asks for one disclosure line; recorded in the lane note.
- G-NB10, no further D0 objections. No change.
- N-NB1, repetition and "get into this state" in the summary. Fixed by the new summary (see G-B2).
- N-NB2, steps. Fixed: the `sys-firewall` condition, "reset the clone to the default `accept` rule", the first read in step 1, and step 3 is "Read the rule again, and list the rules of the first qube:".
- N-NB3, Expected in the indicative and without the firewall half. Fixed: "Starting the clone should fail while the original runs with the same address behind the same net qube, and the net qube should keep the `action=drop` rule." This sentence also no longer carries three identifiers (style-check W11).
- N-NB4, formatting and terms. Fixed: `action=drop` and `action=accept` are in backticks in Actual behavior; "path" and "that entry" are gone; "started last" is gone.
- N-NB5, the count "five" and the repeated virtual-machine note. Partly fixed: the virtual-machine note appears once in the visible text; the fold summary no longer has it. The count stays, because it tells the reader which lines of the fold to skip (the five `qvm-prefs` lines after `qvm-create`). The comment line inside the fold is part of the run log and stays as it was recorded.
- N-NB6, S6 WARN on the model line. Recorded in the lane note: it is the one-line model disclosure.
- O-NB1, a second source for Expected. Fixed: links to marmarek's and unman's comments.
- O-NB2, a workaround. Fixed after a run on the same system (Claude Fable 5.2, 21:12 UTC, `workaround-steps.sh` and `workaround.log` in the proof folder): "Workaround: give the clone its own address before starting it. `qvm-prefs --default ip-clone ip` returned it to an automatic address in my test." The log shows 10.137.0.233 before and 10.137.0.24 after, with the original still at 10.137.0.233. The proof README now has a "Workaround check" section, so the claim is on the linked page.
- O-NB3, "the qube started last wins". Fixed: "The rules written last replace the others there".
- O-NB4, "applies the rules" beyond the run. Fixed: "holds"; the traffic effect is only in the sentence about #1011's test.
- O-NB5, S2 in sentence 1. Fixed: the subject is now "The net qube".
- O-NB6, `sys-firewall`. Fixed (see G-B1).
- O-NB7, "In its test". Fixed (see G-NB6).
- O-NB8, model line. Fixed (see N-B1).
- O-NB9, `[rc=1]` at the end of the fold. Fixed: "The last command counts the qubes left over: it prints 0, and `grep -c` then exits with status 1."
- O-NB10, fact checks. No change needed.

## Choice

All three critics chose option A of PLAN.md. A is kept.
