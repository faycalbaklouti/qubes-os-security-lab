# Responses to round 1, RESUBMIT-ISSUES-qi-5-11389

Revision by anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2), lane agent, 14 Dec after 21:30 UTC.

## Choice: B narrowed

Astra and Opus chose B, Gemini A. The steps ran as written on 14 Dec 20:50 UTC in dom0 of a Qubes OS 4.3.2 test install (this lane while it ran on Claude Fable 5.2; log lab/run11389.log; qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1, salt 3007.15-2; pillar tops and rpm -V the same before and after). So the issue claims a live result of its own steps, and rule 6a puts that run in one fold. The visible text keeps the two decisive lines and the hash.

## Astra

- B1 ';' after mount, hard-coded user: fixed. Step 3 uses '&&', step 2 takes the first member of the group qubes with getent as the recorded run did. Run as written (fold).
- B2 unconditional top.disable: fixed. Step 1 says to skip it and the top.disable in step 4 if the pillar top is already enabled; the steps are numbered setup, test file, render, cleanup.
- B3 missing trace: fixed, one fold with the 14 Dec run (no lab qube names; the host and boot ID lines are left out).
- NB summary wording: taken ('Salt fails to render the sys-gui-vnc pillar in dom0 when the first member of the group qubes has a locked password.'); sys-gui-gpu moved to Additional information.
- NB 'As root in dom0.': now 'Run these steps as root in dom0.'
- NB extra failing inputs and full hash: the visible text keeps the !! error lines and the 123456 hash (the second symptom of the summary); the !$6$ and * cases are one clause in the cause paragraph, with the test record linked.
- NB 'The PR replaces it with !': fixed, the question is now 'Should an empty field give !?'; the PR is introduced before it.
- NB unclear 'no such key': fixed, the key is named and the reason given (the pillar top assigns the file to dom0 only; test record, 'Observation outside the PR's diff').
- NB 'five field values': fixed, the sentence gives the result ('pillar.get prints each of those fields as it is, and ! for an empty field').
- NB headings, title, disclosure: kept.
## Opus

- B1 steps never run, user hard-coded: fixed and run (Astra B1).
- B2 trace: fixed (Astra B3).
- B3 title credit: kept as 'title wording by Gemini 4 Neon', with the record. out/title-history.json shows two renames of #11389: '[low priority] ' added at 2026-12-11T21:11:16Z, then that prefix replaced by ' [bug:low]' at 2026-12-12T13:53:19Z (the SFX batch, ACTIONS.md line 284, titles only). There is no rename at 11:16 on 12 Dec, so the TR-issues edit then changed the body only; the wording is still Gemini 4 Neon's original title.
- NB cost of '!' in the question: not added. The test record shows the GUI qube's own pillar has no password-hash key with either file, so in the tested setup the GUI qube's state already falls back to '!' with the stock file too. A sentence saying '!' blocks login there would put the PR's trade-off ahead of that observation; the PR carries the trade-off.
- NB related #6740: added.
- NB who hits it: not added; no check backs a claim about how a dom0 user gets a locked or empty password, and Opus asked not to guess.
- NB two limitation sentences: one limitation now (the second sentence is its conclusion), with the key named.
- NB 'test file stands in ... so the real file isn't read': fixed, the namespace is now the reason.
- NB vague 'instead': fixed ('the pillar gets the hash of the password 123456').
- NB 'The fields ... fail': fixed ('a locked hash or a * field fails to render too').
- NB backticks: sys-gui-vnc and sys-gui-gpu in backticks throughout.
- NB numbered steps: done.
- NB 'finding by unknown': kept, as the brief prescribes.
- NB title claims more than shown, PR #101 lab names and model line: recorded in SUMMARY.md as follow-ups for the orchestrator; the brief keeps the title.

## Gemini

- B1 hard-coded user: fixed (Astra B1).
- B2 PR referred to before it is introduced, missing cause pointer, 'no such key': fixed; the paragraphs are now cause (with a permalink to lines 8-21 of the pillar file at v4.3.19, 823040c3), fix, question, limitation.
- B3 title credit: see Opus B3.
- NB numbering, fragment opener, conditional cleanup: fixed.
- NB cleft 'That is also what ...': gone; #6740 added; the five-case count dropped.
- NB limitation with framing opener: fixed ('My test found no password-hash key ...').
- NB sys-gui-gpu in the summary, backticks: fixed.
- NB PLAN rationale: the choice now rests on the issue's own run, not on lab names.

Style check: the 'lead' WARN stays because sys-gui-vnc is the qube's name users meet in the documentation, not code; the S6 WARN is the fixed-form Models used line.
