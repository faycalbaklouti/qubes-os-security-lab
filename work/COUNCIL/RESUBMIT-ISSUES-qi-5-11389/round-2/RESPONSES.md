# Responses to round 2, RESUBMIT-ISSUES-qi-5-11389

Revision by claude-opus-5-5 (refusal fallback for claude-fable-5-2; ai-gateway-anthropic route), lane agent, 14 Dec after 22:00 UTC. All three critics keep B narrowed.

## Gemini

- B1 limitation tied to 'my test': fixed. 'In that record, the pillar computed for the sys-gui-vnc qube had no password-hash key with either the stock or the fixed pillar file, because the pillar top assigns that file to dom0 only. So I haven't seen the 123456 hash reach the qube.' The record is the PR's test record (section 'Observation outside the PR's diff'), linked two paragraphs above; sys-gui-gpu is not claimed.
- NB the PR's two changes before its results: fixed ('quotes the hash and gives ! for an empty field', then 'In the same record, pillar.get prints every locked or * field as it is with the PR').
- NB fold trimming: fixed; the version lines (package, Salt), rpm -V and 'pillar tops before' are back, so the before/after pair is complete; the summary now gives the real order (steps 1 to 3, the empty field, then step 4).
- NB passive in the intro: fixed ('Step 3 binds a test file over /etc/shadow ..., so Salt doesn't read the real file').
- NB model line: kept 'title wording by Gemini 4 Neon'; reviewers listed after the last round.

## Astra

- B1 limitation: fixed (Gemini B1).
- B2 no permalink to the observed run: fixed. The 14 Dec log, without host lines, is in proof-for-publish/QubesOS__qubes-issues__11389-steps (README by claude-opus-5-5, style-check 0 failures), and the fold links it as PROOF_URL, which the publisher replaces with the permalink. Same for #11383, #11386 and #11387.
- NB 'R4.3': kept. The template's field takes the release as most reports write it (templates.md: 74% just 4.3 or R4.3).
- NB 'locked password field such as !!': taken.
- NB intro sentence: fixed (Gemini NB).
- NB source link lines 4-21: taken, so the link shows how Salt picks the user.
- NB PR result sentence: fixed.
- NB 'GUI qube': replaced by the qube's name.
- NB title, Expected, Actual, model line: kept as Astra advised.

## Fable (no blocking point)

- Limitation paragraph: fixed with Fable's wording, adapted.
- Link next to the !$6$/* claim: moved there; the PR paragraph now says 'In the same record'.
- 'GUI qube': fixed ('the state applied in the sys-gui-vnc qube').
- Fold header lines and summary order: fixed.
- How to tell whether the top is enabled: added (/srv/pillar/_tops/base/ lists qvm.sys-gui-vnc.top), as the test script read it.
- Model line: lists every critic that completed a round, as the disclosure rule asks for every model that did part of a step.
- Title: proposed to the orchestrator (title.proposed.txt); Fable's shorter variant 'sys-gui-vnc pillar fails to render when the dom0 password is locked [bug:low]' replaces it (67 characters).
- Who gets a locked password, what a state apply shows: no change without a run, as Fable allows.
