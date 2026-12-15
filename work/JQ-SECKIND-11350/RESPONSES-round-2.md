# Round 2 responses (JQ-SECKIND-11350, plan)

Choice: option B, as all three critics chose. The revised texts are at the end of PLAN.md ("Decision after round 2") and are the round 3 artifacts.

## openai/gpt-6.3-astra
- B1, "pacman installs it as root in the template and so in every qube based on it" reads as an install in each qube. Accepted. Sentence 1 now states the effect as the security team does (QSB-122, qsb-122-2026.txt lines 98-100: "If a template is compromised, then all the qubes based on that template will also be compromised"): "an attacker who controls an update mirror can compromise the template and every qube based on it, because pacman accepts packages signed with the key copied from the public template RPM". pacman is no longer said to install anything outside the template. Your replacement was not taken word for word: it drops the boundary (the template and the qubes based on it) that D4.1 asks for, and "could" hedges a capability the issue demonstrates (W4).
- B2, universal precondition. Accepted: replaced by the security team's scope form, "Only systems with a community Arch Linux template built since `f077e5e` are affected" (Fable B1, Gemini B1; QSB-122 "Affected systems"). It bounds where the bug can be and claims nothing about every build. Your conditional form was not used: it hedges the one fact the thread confirmed (Antiz96, #issuecomment-7584528188, confirmed the f077e5e regression).
- NB1, test conditions. Accepted: "installed a package from a test repository signed with the copied key" in all three.
- NB2, #83 Shown against the build proof. Accepted in substance: "the build scripts at stock `02f6d3b` left the pacman master secret key on disk after `09_cleanup.sh` (below)", which is what the block right below it and the proof table show. The patched result is not repeated; that same block shows it.
- NB3, #712 verifier. Accepted: "`pacman-key -v` in one AppVM accepted a signature that a sibling AppVM made with the key read from the template's disk".
- NB4, drop the installation claim from the PRs. Rejected: neither PR's own test installs a package, so the PRs' grounds would carry no demonstration of the attack (D4.1 "Shown"); Fable B2 and Gemini B3/B4 asked to keep it. It stays one clause.
- NB5, classification and placement. No change needed.

## ai-gateway/gemini/gemini-4-neon
- B1, universal precondition and missing community scope. Accepted (see GPT B2); "community" is in all three. The parenthetical "(confirmed on the two published builds above)" was not added: the "Only ... are affected" sentence claims nothing about every build, so it needs no qualifier, and one fewer parenthetical (S11).
- B2, boundary phrasing, nested relative clause, vague attacker. Accepted: sentence 1 rewritten (see GPT B1) with one relative clause and QSB-122's attacker ("An attacker who controls an update mirror", line 48). On "AppVM": the boundary clause says "every qube based on it" in all three items (the QSB term, which covers disposables); #712 keeps "AppVM" only where it reports its own test, which used AppVMs, as its table does.
- B3, #83 Shown overstates the chroot proof; two parentheticals; "it"; agent; aspect. Accepted: "the build scripts at stock `02f6d3b` left ... on disk after `09_cleanup.sh` (below)" (one parenthetical), then "in QubesOS/qubes-issues#11350 pacman in the published R4.3 template installed ... signed with that template's key" (pacman as agent, past simple, no ambiguous "it").
- B4, #712 unqualified commit; Shown order; key source; verifier; agent. Accepted: "`qubes-builder-archlinux` `f077e5e`"; Shown leads with the install (matches sentence 1), then "in the test below, `pacman-key -v` in one AppVM accepted a signature that a sibling AppVM made with the key read from the template's disk".
- NB1, word-count framing. Accepted: the decision is judged by D0; the T6 overlap with each item's cause sentence is the accepted cost of insert-only.
- NB2, "public template RPM" and SigLevel. Accepted, both.
- NB3 and NB4, defects in the existing bodies. Out of scope for this insert-only edit (brief: insert, don't rewrite); recorded as follow-ups in the lane SUMMARY.

## anthropic/claude-fable-5-2
- B1, universal precondition; T6; "how common"; community. Accepted with your wording; "Arch template" and the repository-qualified commit on #712. The T6 overlap with the cause sentences remains because the precondition slot needs it.
- B2, Shown hides the test repository. Accepted in all three.
- NB1, attacker sources. Accepted and checked: QSB-122 lines 48 and 83-84; `template_archlinux/04_install_qubes.sh` line 30 enables `https://mirrors.kernel.org/`; `arch-chroot-lite` README lines 35-40. Attacker is now "an attacker who controls an update mirror" (no nested clause). Added to PLAN.md.
- NB2, "can sign" ties the wrong act to the attacker. Accepted: the attacker's position is the mirror; the mechanism is "pacman accepts packages signed with the key".
- NB3, question 3. Accepted: the boundary clause uses the project's own wording (QSB-122 lines 98-100; `arch-chroot-lite` lines 22-24 "can compromise the built TemplateVM and all VMs based on it"), stays outside Shown, and has one "it" whose only antecedent is the template.
- NB4, #83 Shown. Accepted (see Gemini B3).
- NB5, #712 garden path and T6 sentence. Accepted: `pacman-key -v` is the verifier; the "keep the key until re-keyed" sentence is gone.
- NB6, terms per body. Accepted: "Arch Linux template" on #11350 and #83, "Arch template" on #712, "public template RPM" everywhere; "qube" in the boundary clause; "AppVM" kept for #712's own test.
- NB7, edit check. Accepted: re-fetch title, body, labels and comments right before each PATCH and stop on any change since the 13:24 UTC snapshot; after each PATCH, fetch back and record a diff that shows only the tag and the inserted paragraph.
- NB8, outside this edit. Out of scope; recorded as follow-ups in the lane SUMMARY (stale "Other published builds were not checked" on #11350, #712 paragraph 1 names the AppVM as the signer, `Co-authored-by: sisyphus-dev-ai` on both PR commits, headings and bullets in both PR bodies).
