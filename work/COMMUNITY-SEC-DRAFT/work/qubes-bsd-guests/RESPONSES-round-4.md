# Responses to council round 4: EXP-U54-BSD-GUESTS-base-errata

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: blocking (3 valid critiques, 2 blocking points, both from openai/gpt-6.3-astra). ai-gateway/gemini/gemini-4-neon and anthropic/claude-fable-5-2: ready after the non-blocking changes. Round 4 was the last regular round, so the revised text goes to one arbiter round (round 5).

## Blocking points (openai/gpt-6.3-astra)

1. "If the overflow can be exploited, the attacker would gain control of that program" stated a consequence that neither the erratum nor the comparison establishes. Fixed, close to your wording: "With a crafted answer the attacker can attempt to exploit that overflow in a program that looks up a name. I verified that the shipped resolver lacks the fix. I didn't establish whether a malicious answer could give the attacker control of that program in the OpenBSD qube, and I didn't write an exploit." SECURITY.md asks what the attacker gains; the text now names the possible gain only as the open question.
2. `[sec:mid]`: use `[bug:mid]`, or let the arbiter decide whether a verified missing upstream security fix meets D4.1. Not changed here; put to the arbiter round, as you suggested. The other two critics keep `sec` (Fable gives four reasons in its choice: the four grounds are in paragraph 1; OpenBSD labels 015 "SECURITY FIX" for a buffer overflow; Qubes bulletins use "can attempt to exploit" for a plausible path with no working exploit, and SECURITY.md says a proof of concept isn't required; a `bug` tag on a text sent through the vulnerability form would contradict its channel). The kind and priority come from the verifier's verdict, which the lane brief fixes.

## Non-blocking points

anthropic/claude-fable-5-2
1. and 2. Facts checked; contact request first. No change.
3. The contact request's link sentence read as if the link works. Fixed: "The "Security problem" link on the new-issue page opens the same form, so it doesn't work for me either." POSTING.md asks the judge to check this logged in before posting.
4. "dom0 showed a pending update only after" claimed more than two queries show. Fixed: "dom0's `updates-available` flag was unset before the template started and set after I ran the check by hand."
5. "Only" was lost. Fixed: "Only the Xen kernel matches the README row "8.0, errata up to 035": it is built with all 26 kernel errata."
6. The attacker named too narrowly. Fixed: "A malicious net qube, or anyone who can forge DNS answers on the network path, can answer the DNS queries of an OpenBSD qube." DNS answers are unauthenticated by default, so this holds by design, with the same standing as the net-qube case; SUMMARY.md tells the priority judge.
7. W3 "answers of a qube". Fixed, as 6.
8. S2/S6/W9 in sentence 2. Fixed: "The drop 1 template parses those answers with a libc that lacks OpenBSD erratum 015, the fix for ...".
9. W4 stacked hedges. Fixed: "can attempt to exploit".
10. The repeated "can be exploited". Fixed, as blocking 1.
11. "lists" and the undefined "limit". Fixed: "In the shipped template on Qubes OS 4.3.2, `syspatch -l` lists no patch. The libc in the image file has the old bound that erratum 015 lowers. I read it from the file, not in a running qube."
12. "Affected are networked qubes that run on". Fixed: "Affected: qubes with a net qube that are based on the template as shipped, release ..., package ...".
13. S6/W11 in the update-check sentence. Fixed: "The template starts its update check only when dom0 sets the service key `qubes-update-check` to 1. The rc script and its starter read the key once at boot."
14. The guide lines: why they are wrong. Fixed: "`syspatch` updated X too (three of the 35 patches are X errata), so the guide's lines 63-64 and 74, which say X is only updated with a new template package, are wrong."
15. The opt-out phrase. Fixed: "and leave it off only where dom0 sets the key to 0."
16. Fold order and names. Fixed: the fold behind the table comes first ("Nested Qubes OS 4.3.2, second run: syspatch -l, syspatch -c and the hashes before and after the updater (the table above)"), the analysis-host comparison second, then the first run and the two short runs.
17. POSTING labels. Fixed: if `createIssue` doesn't apply the labels, the labelling stays with the maintainer.
18. POSTING form fields. Fixed: package `qubes-template-openbsd-8`, version `8.0.1-1`; the release is in the description.
19. to 23. Channel, program names, limit sentences, net-qube block, trade-offs. Kept.

ai-gateway/gemini/gemini-4-neon
1. "the resolver's limit". Fixed, as Fable 11.
2. Sentence 2. Fixed, as Fable 8.
3. Paragraph 2 sentences. Fixed: "Affected: ..." and "A running qube keeps the old files until it restarts after the template update."
4. W7 "rebuilt against it". Fixed: "rebuilt against the patched libraries".
5. The Linux agent link. Fixed: lines 9-12 (the default lists, without disposables) and 66-82.
6. The guide-lines sentence and the link label. Fixed, as Fable 14, with the label "63-64".
7. W11 and S6 warnings. Kept with their reasons (the three names are needed for the rebuild; the model line is one line by rule); SUMMARY.md has one sentence on each.
8. Omission markers in the folds. Fixed: folds with non-contiguous lines now show "[... lines N-M of the log ...]", and fold 5 keeps the `[rc=0]` line.

## Checks

`style-check.txt`: advisory 0 failures, 2 warnings (W11 on the three program names, S6 on the `Models used:` line); contact request 0 failures, 0 warnings.
