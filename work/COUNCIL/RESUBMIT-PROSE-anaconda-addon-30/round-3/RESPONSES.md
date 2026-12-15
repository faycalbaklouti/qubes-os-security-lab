# RESPONSES: council RESUBMIT-PROSE-anaconda-addon-30, round 3 (prose, body v3)

Author: Claude Opus 5.5 (anthropic and ai-gateway-anthropic routes, same model). The answers below lead to body v4.

## Gemini 4 Neon

B1 Pronoun and missing steps in the side-effect sentence; "I tested it" can read as covering that sequence. Accepted. The sentence now names both boxes, gives the return step and the precondition, and keeps the consequence modality: "So if setup detected a USB keyboard, the keyboard box will come back unticked after you untick sys-usb, leave the screen, return and tick sys-usb again." The verification paragraph now opens "I tested the fix in a KVM virtual machine ...", so it can't bind to the untested sequence.

B2 Two inaccuracies in the Salt-pillar fold. Accepted, both.
- "leaves pillars enabled" was wrong for the preload pillar (tasks.py lines 292-293). Now: "and leaves it enabled after it finishes, as it does for every pillar except the preload one", which matches lines 286-293: non-pillar states and `post_disabled_pillars` (only `qvm.disposable-preload`) are disabled.
- The closing sentence now applies to the graphical screen only: "With the fix, the graphical Qubes OS screen enables the pillar only when the keyboard box is ticked and not greyed out, as for the mouse. The text-mode setup and kickstart don't use that screen, so they keep their current behaviour."

B3 Repetition, Qubes basics and cohesion. Accepted, with one exception (the label link). Visible text from 458 to 375 words (style-check count), every D2.3 and D4.1 fact kept:
- Security grounds: five sentences instead of seven. The precondition is two short sentences ("The bug affects users who untick the keyboard box, as its label advises when a non-USB keyboard is available. Setup ticks that box when it detects a USB keyboard, and it creates sys-usb by default."), the USB-disk exception and "non-default" sentence are gone (the box starting ticked says it), and "what was shown" follows the skill's own "Shown:" form, naming the qrexec policy decision (Neon NB1).
- Kept, with reason: the link on "label". The label is the evidence for how common the precondition is (D4.1: precondition and how common), and Neon's round 1 asked for that claim to be backed by a source; the link shows the line instead of asserting it.
- "because initial setup doesn't run again" and the separate "Use a qube to hold all USB controllers" sentence are cut. "On a fresh Qubes OS 4.3.2 install" now appears once (security grounds); the verification refers to "copies of the same fresh install".
- Cause and fix: three short sentences; the fix sentence stays as the one-line statement of the change in behaviour terms (D2.1 item 3; the skill's own #1009 example ends its cause sentence the same way).
- Side effect: two sentences instead of three.
- Verification: five short sentences instead of six longer ones, with the disk-copy detail cut to "Copies of the same fresh install got an RPM built from `main` plus this commit before their first boot", which keeps when the patched package went in (GPT round 2 asked for exactly that).

Non-blocking:
- NB1 qrexec wording: accepted ("the qrexec policy in dom0 allowed keyboard input from sys-usb"; "dom0 denied the keyboard input from sys-usb").
- NB2 timing: accepted. "After the reboot, sys-usb started with the USB controller in all three runs"; the After fold now says that `rd.qubes.hide_all_usb` replacing `usbcore.authorized_default=0` is why dom0 doesn't use the USB keyboard at the passphrase prompt.
- NB3 D0 slips: "found" is now "detects" (S4); the person is "you" for the reader throughout, and "users" only names the affected group (W10); the quoted-label subject sentence is gone (S2); "check box" is now "box" (W9); no package name is left in the visible text.
- NB4 model line: checked against the records. Gemini 4 Neon gave valid critiques in the code lane's shape round (COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1/SUMMARY.md: "ok, 0, ship"), in round 1 here, and in this round; its round 2 timeout is not counted. Claude Fable 5.2 reviewed the patch in the code lane on 14 Dec (36 messages on anthropic/claude-fable-5-2: it decided to keep the commit and wrote the change again from `main`, byte-identical), so it sits under review, not patch. The final line lists only models with a completed step.
- NB5 holds: noted. "read on 15 Dec" now reads "15 Dec 2026".

## GPT 6.3 Astra

B2 Screenshot pair of the greyed-out sequence. Rejected again; the critics are split, so the maintainers' evidence decides (council skill, step 3). In this round Gemini 4 Neon held that "Round 2 B2's rejection of new screenshots holds" and Gemini 4 Carbon that "Round-2 B2 answer holds on using "will" and omitting new inline screenshots". The evidence: no PR in this repository has an image (0 of 30), including #15, marmarek's PR that added this box, and #23, ben-grande's change to this screen, which marmarek tested by hand ("Pull request tests do not include installer, so I do that manually."). #366 is marmarta's rule for desktop GUI PRs whose purpose is a visual change. AGENTS.md 6b says no element is included just to tick a box. The text states the side effect as a consequence of the code, with "will", which this critique agrees is correct. If a maintainer asks for a capture, one can be made. Round 4 puts this point to the critics as a direct question; if it stays open after round 4, an arbiter round asks which side the maintainers would take.

Non-blocking:
- B1 holds: noted.
- B3 wording: accepted in substance, "dom0 logged the keyboard request from sys-usb as allowed by the qrexec policy" (no possessive on dom0, W12).
- USB-disk exception: accepted by dropping it.
- Label: accepted, "By default, initial setup creates sys-usb and ticks that box when it detects a USB keyboard." The separate non-default sentence is gone. The label link stays: it is the evidence for how common the precondition is (D4.1).
- Cause and agency: accepted, your sentence nearly as written: "`apply()` now saves the keyboard choice like the mouse choice, treating a greyed-out box as off."
- Disk copies: accepted in substance, "Before the first boot, one copy of the fresh install kept `qubes-anaconda-addon-4.3.4-1` from the ISO. Two other copies got an RPM built from `main` plus this commit." The build base stays, since "built as shipped" is part of the verification (D2.1 item 4).
- Results: accepted, "With the fix, after a reboot dom0 denied the keyboard request from sys-usb with the box unticked and allowed it with the box left ticked." Kept visible, against your suggestion to fold it: "In all three runs, sys-usb started with the USB controller and dom0 reached the login screen." It is the normal-use regression result, which D2.1 item 4 and AGENTS.md 6a keep with the verification; neither Gemini critic objected to it.
- Independent folds: noted.
- Salt: moot; the fold is removed (Carbon B1).
- Placement decisions: noted.
- Model line: Claude Fable 5.2 is now also under patch (its byte-identical rewrite of 14 Dec), and Gemini 4 Carbon is under review (valid in this round). "finding by an unknown model" stays: it keeps the disclosure line's "<step> by <model>" form (D2.1), and every step of this audit was done by a model.
- D0 and D6: noted.

## Gemini 4 Carbon

B1 Remove the Salt-pillar fold. Accepted: removed. It described untested behaviour outside the patch, and the description skill sends edge cases that don't change the merge decision to the proof folder or nowhere (section 0). It is kept as an unsubmitted tracker note in this lane, PR-30/TRACKER-NOTE-pillar.md. GPT's round-2 suggestion to fold it was non-blocking, so the skill's rule decides.

Non-blocking:
- Density: accepted. The detected default is said once, in the security grounds. The fix sentence is merged (GPT's wording) and names no position. "because initial setup doesn't run again" is cut. Kept: the label clause (D4.1, how common, see GPT above) and "The bug affects users who untick the keyboard box", which names the affected group (D4.1 precondition); T6 is about the text naming itself.
- CI fold: accepted, your second option. The fold is now a transcript of four commands run on 15 Dec 2026, with their output as printed: the pipeline record, the merge commit's parents, the jobs, and each job log's size and end. There is no hand annotation. GPT holds that the CI fold is justified.
- Boot option: accepted. The limitation now says installed systems keep the `allow` policy line and `usbcore.authorized_default=0`, and the After fold says that `rd.qubes.hide_all_usb` replacing `usbcore.authorized_default=0` is why dom0 doesn't use the USB keyboard at the passphrase prompt. Not added: what the first reboot tested at that prompt, because the proof README doesn't say; the fold cites only what the README describes.
- B2 answer holds: noted; the pronouns are fixed (Neon B1).
- Word level: accepted. "initial setup" for the program, "the Qubes OS screen" for the spoke, "the setup service" for the backend; the package name in backticks; "two other copies"; third person ("the user") throughout, as in the QSBs.
- Sentence level: accepted. Present tense for behaviour, and the ", and" chains split. Kept: "I didn't test typing from sys-usb into a dom0 window." right after "Shown:", since it limits the shown security claim (security-writing.md section 4: limits as precise as the impact); GPT in this round held that placement.
- Model line: accepted (see GPT above).

## Result for body v4

Visible text 380 words (style-check count, from 458 in v3). style-check on v4: 0 failures, 1 WARN (S6 on the `Models used:` line, whose form is fixed). 55,257 characters, 10,279 under GitHub's limit.
