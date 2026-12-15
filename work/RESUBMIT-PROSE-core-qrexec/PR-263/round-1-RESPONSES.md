# Round 1 (plan): answers to every point

Council item RESUBMIT-PROSE-core-qrexec-263, round 1, kind plan, artifact `PLAN.md`. Result: blocking, three valid critiques, seven blocking points. Author of the plan and of these answers: Claude Fable 5.2. The decision is at the end of `PLAN.md`; the text written to it is the artifact of round 2.

## GPT 6.3 Astra (verdict: blocks submission)

Blocking:

1. The plan defers the demonstrated effect to the table. Accepted. The grounds now state the observation: "Shown on Qubes OS 4.3.2 with the official packages: dom0 logged the RemoteVM picked in the prompt, but the file reached the qube the caller named. A `target=` redirect ended the same way." Sources: `logs/live/1-official/G1-filecopy-named-remotevm.txt` and the line `FAIL redirect` of `logs/live/1-official/regression-test.txt`, both in the "Before" fold.
2. The six published folds are taken as sufficient without a check against D2.6. Accepted, in two parts. The regression logs had no invoking command: the first fold now ends with `kit/repro-run.sh` as published (sha256 `2d068f0a...`, equal to the file at the tracker commit), and its note says that each `regression-test.txt` is the output of that script, run by `kit/run.sh`. I wrote out no command line of my own. The regression fold had only the run with the change: it now has `logs/live/1-official/must-keep-working.txt` and `logs/live/1-official/G4-local-ask.txt` before their patched counterparts, and its summary is "Must keep working: official packages, then with this change". The body has 46,077 characters; GitHub takes 65,536. A check after each build compares every fold block with its file: 16 are identical and 9 differ only by the cut header field.

Non-blocking:

1. Visible structure, choose A. Not followed for the table; see the decision in `PLAN.md`. The plain paragraphs, the commit's reasoning and the short verification note are as the point asks. The reason for going to B: with the observed result now inside the grounds (blocking point 1), the first two paragraphs already say what happens with the official packages in both cases, and a table would say it again with the kit's qube names. The repository's bodies carry no table (guide section 6), which the point itself notes.
2. "When it names no target": a file copy does not name its own destination. Accepted in substance: "when the caller names no target and the user picks a RemoteVM in the dom0 prompt". I kept the third person instead of "you", because the grounds speak of "the user" and one person through the text reads better (T2).
3. Give the compromised qube the action and remove "there". Accepted: "a compromised qube can send a call to the RemoteVM it names even after the user picks another one in the dom0 prompt, or an `allow` rule redirects the call with `target=`."
4. Separate applicability from the demonstrated effect. Accepted: "RemoteVMs aren't configured by default." Then one sentence each for the calling side, for the two conditions (one relay qube; the other system must allow the call to the named qube) and for the limit on `deny`. Nothing says the receiving policy or a denial was bypassed.
5. Facts 4 to 8. Accepted: the requested and the resolved target stay distinct, and the reason for the name carries the UUID case: "The relay looks RemoteVMs up by name, so a call that gives its target as `uuid:...` now reaches it too." `requested_target=` is left out.
6. Introduce the table with the requested and the selected target; keep the three package states. Not followed as a table (point 1). What the point protects is in the prose: the grounds name the caller's target and the user's pick; the verification says that with the change the file lands in the picked RemoteVM "whether the caller names no target or another RemoteVM"; and the third state is scoped to what ran in it: "With the official packages installed again, the file went to the named RemoteVM again." The scripted regression results stay folded.
7. Facts 16 and 17 are in the unit fold; don't imply that hosted CI passed. Accepted. The unit fold starts with a note: the same 47 tests of the GTK prompt fail in the CI image on `main` and on the commit, because the container can't start the sandboxed icon loader, and every test passes in the Fedora 41 container. The visible text claims only that the two new tests fail without the parser change. The earlier socket failure and its repeats stay on the proof page.
8. Evidence outside the body. Agreed. Fact 25 is left out, not linked.
9. Log headers, choose A. Agreed: `[...]`, disclosed once without naming the setting, and no sentence that claims the blocks are unchanged.
10. First person and the actual topology. Accepted: "I tested the same change on 4.3.15, as RPMs in dom0 of one Qubes OS 4.3.2 system that played both sides." and "On `main`, which is 4.4, I ran only the unit tests and lint." The `release4.3` conflict and the patch for it are one sentence and a clause.
11. References and disclosure. Agreed. The order after the folds is the issue line, the model line, the disclosure. The link is the permalink of `CONTEXT.md`. The model line is checked against the finished rounds before the item is queued.

## Gemini 4 Neon (verdict: blocks submission)

Blocking:

1. The grounds omit the boundary, defer what was shown to a table and leave the redirect unproved in the visible text. Accepted. The first sentence of the grounds says what the compromised qube can do against dom0's decision (the user's pick in the prompt, or the `target=` of an `allow` rule). The observed result for the prompt and for the redirect stands in the paragraph. The calling side has its sentence ("the stock `ask` rule for file copies is enough"), and the limit on `deny` is the last sentence.
2. Visible scope: the table, the kit's identifiers, commands and counts. Accepted: Option B. The visible text has no table and no kit name. Fact 10 is "as RPMs in dom0"; the `rpm` commands and package names are in the folds. Fact 13 is one clause without a count: "Other local and RemoteVM calls give the same results as before". Fact 14 is one clause: "the two new tests fail without the parser change".
3. A visible note about the cut field. Accepted. The note is inside the first fold.
4. The model line credits the finding of an issue marmarek filed, and fixes the reviewers too early. Accepted: `finding of the redirect case by Gemini 4 Carbon`. The checker takes it (the step word is still `finding`), but its S6 detector warns about the length of the line; that warning is answered in the lane notes, and the wording stays. The reviewers are read from both council records, with any fallback model, before the item is queued.

Non-blocking:

1. First-sentence agency and scope. Accepted: the caller names no target, and the cause paragraph starts "For every call to a RemoteVM".
2. The limitation drifts out of the first person. Accepted: two short sentences with `I`.
3. A separate sentence for the UUID change. Accepted: it is a clause of the reason for the name.
4. D0 guards missing from the plan. Accepted: W11, W12, W4, W7 with T2, and S6 are in the decision. In the text no sentence has three code spans or a semicolon, and the checker's detectors report nothing above INFO but the model line.
5. Folds before the trailer lines. Confirmed: the six folds sit between the visible text and the three trailer lines.
6. The doubled file name in FACTS.md. Done: the body uses the permalink with one `README.md`.

## Claude Opus 5.5 (verdict: blocks submission)

Blocking:

1. The proof link of fact 27 points to a page that doesn't exist (FACTS.md shows `.../README.md/README.md`). Accepted. The decision in `PLAN.md` gives the exact URL, and the body links exactly https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md . I fetched it without credentials: HTTP 200, and the raw file has the sha256 of the code lane's README (`9620bb16...`). The body has no link to a single log; its folds name each log by its path in the proof folder.

Non-blocking:

1. The table shows another case than the first sentence; use a two-row table. The fault is gone, by another route than the one proposed. I first built the two-row table: with full transport strings it wrapped inside the strings, and with only the target part it still needed the kit's qube names. Then the other two critiques arrived, and the observed result moved into the grounds. So the text has no table: the issue's case and the redirect case are each told once, in words (decision in `PLAN.md`).
2. Fact 3 repeats other facts. Accepted. No sentence on the `affects-4.3` label; only the `release4.3` clause.
3. Security grounds written slot by slot. Accepted. Plain sentences, attacker as subject, `Security grounds:` as plain text.
4. An unclear "there". Accepted; the sentence now is GPT's form of it (see GPT, point 3), and the relay condition has its own sentence, which keeps each under 35 words.
5. The limit a maintainer will ask about. Accepted: "A rule that denies the named RemoteVM still denies the call." Present tense, from the code: `evaluate()` takes the first rule that matches the request and calls its action, and `Deny.evaluate()` raises (`qrexec/policy/parser.py` on `main` `af105736`, lines 1838-1857 and 1117-1145). That the other system's policy still applies is the condition before it. Nothing says it was run for this commit.
6. The limitation sentence carries two propositions. Accepted. Two sentences, and the `release4.3` clause has its own, without an offer.
7. The note about the cut log field is visible prose. Accepted. It is the first line inside the first fold.
8. Fact 15. Agreed. The counts stay in the unit fold.
9. The model line credits the finding wrongly. Accepted (see Gemini, blocking point 4).
10. Cause and fix should keep the commit message's wording. Accepted. The third paragraph uses the commit message's sentences; the added clause on `@default` and the caller's name ties them to the two symptoms.
11. Order of push and body edit. No change to the text. The judge pushes the commit and sets the body in one action (the code lane's push.md, step 6); the context file for later rounds says so.

## Process note

Round 1 started at 20:06 UTC. Claude Opus 5.5 answered at 20:20; the other two critics got a critic slot only after an hour, because about fifty council rounds of other lanes were waiting on aws2 for 16 slots. At 21:06 I started round 2 on a text that followed the first critique alone. When the other two critiques arrived at 21:19, none of round 2's critics had started, so I withdrew that run before it used a slot (its folder had only the inputs) and started round 2 again on the text that answers all three.
