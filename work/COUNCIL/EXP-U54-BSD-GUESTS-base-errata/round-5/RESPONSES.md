# Responses to council round 5 (arbiter round): EXP-U54-BSD-GUESTS-base-errata

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (3 valid critiques, 3 blocking points, all from openai/gpt-6.3-astra). ai-gateway/gemini/gemini-4-neon and the slot named anthropic/claude-fable-5-2, answered by claude-opus-5-5: ready after the non-blocking changes. Claude Opus 5.5 also wrote the text, so the independent critiques are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. The round-5 texts are kept as `advisory-round-5.md` and `contact-request-round-5.md`.

## The two arbiter questions

1. Kind. ai-gateway/gemini/gemini-4-neon and the Anthropic slot keep `[sec:mid]`; openai/gpt-6.3-astra holds `[bug:mid]`. I follow the arbiter majority and the review that set the tag. The reasons the two give are the maintainer's own: SECURITY.md asks "what an attacker controls (a qube, the network, a device), and what they gain" and says "A proof of concept helps but isn't required". The attacker is a net qube or the network, which SECURITY.md lists by name. The flaw is a buffer overflow that OpenBSD labels "SECURITY FIX", in a parser of input the attacker controls, across the boundary from net qube to client qube. "Can attempt to exploit" is the project's form for a plausible path (QSBs, SECURITY-WRITING.md section 4). A `bug` tag would also contradict the private channel, which the maintainer reserves for security problems. The early-testing status keeps the priority at `mid`.
2. Framing. All three keep it: the missing fix as the security grounds, then the two gaps in the update path that `syspatch` can't close by itself. Kept.

## Blocking points (openai/gpt-6.3-astra)

1. `[sec:mid]` against `[bug:mid]`. Kept, as decided above; your reasons are recorded here for the posting judge.
2. T7, drop 1 results written as if they held for both drops. Fixed: "on drop 1 the template's updater installed them all", "On drop 1, the update also left two statically linked Qubes programs with the old resolver code", "On drop 1, the template's own updater, `qubes.InstallUpdatesGUI`, installed the missing patches. On drop 2 I only listed the patches it offers:" and "On drop 1, the updater left three statically linked Qubes programs unchanged."
3. T7, the contact request's "opens the same form, so it doesn't work for me either". Fixed: no attempt through the link was recorded, so the sentence now says only what the repository shows: "On the new-issue page, the "Security problem" link points to the same form." (`.github/ISSUE_TEMPLATE/config.yml`, lines 3-4.)

## openai/gpt-6.3-astra, non-blocking

1. T1/T2, the opening. Fixed with the wording of the Anthropic slot, which states the problem first: "The OpenBSD template ships a libc without OpenBSD erratum 015, ...", then the attacker sentence.
2. The title. Changed, but not to the update check alone: "OpenBSD template ships an unpatched DNS resolver, and its update check is off [sec:mid]". It names the flaw as a user meets it and the gap in the update path, with the kind decided above.
3. W4/S3, "dom0 isn't told". Fixed with the wording of the Anthropic slot: "But the template never tells dom0 that the update is waiting, because its update check stays off unless dom0 turns it on."
4. W3/S6, the drop 1 bare-metal sentence. Fixed: "Drop 1 logged the same line on bare metal."
5. W7/S2, "Affected: qubes with a net qube that are based on the template". Fixed: "Affected: networked qubes based on the template as shipped, ...".
6. T2/T7, the README row. Fixed with the wording of the Anthropic slot: "The README row "8.0, errata up to 035" holds for the drop 1 Xen kernel, which has all 26 kernel errata, but not for the base system of either drop."
7. The two-row table. Kept.
8. T7, the dom0 code paragraph. Fixed with your wording: "Going by the dom0 code, neither the update widget nor the Qubes Update tool then flags the template on its own. I didn't check that on screen. The proof page links the code." The four code links are in the table of the proof page.
9. W11, the three program names. The sentence is split, so no sentence names more than two; the names stay.
10. S2/S3, the sentence on the guide. Fixed: "So the tester guide is wrong at lines 67-68 and 85, where it says X is only updated with a new template package."
11. T2/T7, the order of the remedies. Fixed: the agent default comes first, then the rebuild, then a patched base as an option.
12. D2.6, the drop 1 update fold. Fixed: the fold now shows the manual check and the start and end of the updater run (lines 26-81 and 150-207); only the Get/Verify and Installing lines of patches 001 to 034 are left out, with a marker.
13. D6/T7, "I've already published the test logs". Kept; POSTING.md item 1 publishes the folder before the text goes out.
14. T4/T5, the contact request. Kept; it names the template and its versions only in the form's version field.
15. S6, the model line. Kept.
16. C1.3, repository norms. Noted; the text cites this repository's own files for every rule it claims.

## ai-gateway/gemini/gemini-4-neon

1. T7/S2, the contact request sentence. Fixed, as blocking point 3, with a short subject.
2. W11, the static programs. Fixed: the names are split across sentences, and the stripped program is named on its own: "The third, `qgui-xwin`, is stripped, so I couldn't check it by symbol name."
3. The remedies: order, modals and the guide sentence. Fixed: the agent default leads ("should"), the rebuild follows, and the guide sentence has a short subject. I also added the precedent you found: "Drop 2 already reads a missing `qubes-user-doas` service as on (qubes-user-calls-setup line 8)."
4. S2, the opening sentence and its repetition of "answer". Fixed with the new opening, which no longer repeats it.
5. T7/W7, the four verification sentences. The ambiguous "it" is fixed ("I read the bound from the image files, not in a running qube"). The sentences stay separate, because they keep the live check on Qubes OS 4.3.2 apart from the file read.
6. S3/S2, paragraph 2. Fixed, as Astra point 3; the README sentence moved to the errata paragraph.
7. S6, the long sentence on what the errata cover. Fixed: split before the `dbupdate` clause.
8. W3, "Drop 1 has the same check". Fixed, as Astra point 4.
9. T7, the agent's `os` feature. The sentence is gone from the text with the condensed code paragraph; the proof page says the agent asks dom0 to set `os` to the output of `uname -s`.
10. The title length. Now 77 characters before the tag.
11. POSTING.md item 9, the order of the two trailer lines. Fixed: "ending with the `Models used:` line and then `Written with AI assistance.`, in that order."

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. T1/S2, the opening sentence. Fixed with your two sentences, keeping "a program" where you wrote "any program": a program with its own resolver or its own static copy doesn't go through the shipped libc, so "any" would claim more than the evidence.
2. The QSB form "in order to take control". Declined: round 4 blocked on a gain stated as a consequence, and the text now names the gain only as the open question, which SECURITY.md accepts.
3. T7, "The template installs the fix with `syspatch`". Fixed differently: "says errata arrive through `syspatch` in the template, and on drop 1 the template's updater installed them all."
4. S3, "dom0 isn't told". Fixed with your wording.
5. T2, the README row mentioned twice. Fixed with your wording, in the errata paragraph only.
6. W9, one name for the service. Fixed: "the `qubes-update-check` service ..., that is, when its qubesdb key is 1".
7. The ambiguous relative clause in "Affected:". Fixed, as Astra point 5.
8. T1/W4/W7, the dom0 code paragraph. Fixed, as Astra point 8.
9. The causal claim. Fixed: "On drop 1, running the check by hand set that feature, which had been unset." The drop 1 update fold shows the three lines (`dom0_updates_available_before=UNSET`, `notify_rc=0`, `dom0_updates_available_after_manual_notify=1`), and the proof page says so.
10. The table cell "17". Fixed: "17: the nine userland errata and eight kernel errata". The proof page explains why drop 2 offers fewer, as read from `syspatch`.
11. W12, "The comment of the rc script". Fixed: "A comment in the rc script says ...".
12. The title. Changed close to your wording; see Astra point 2.
13. The repeated analysis-host folds. Declined: the drop 1 fold is the only place in the text that shows the drop 1 libc hash, which the "byte for byte" sentence rests on, and the drop 1 file types of the static programs.
14. Cutting the feature list in the drop 2 fold. Declined: the list shows the template's features after install, with no `os` feature, which bears on the update tool sentence.
15. W11. Moot after the split.
16. The contact request. Kept, apart from blocking point 3.

## Checks

`style-check.txt`: advisory 0 failures, 1 warning (the `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures, 2 warnings (W11 on the three program names in one sentence, which the reader needs together; S6 on the model line).
