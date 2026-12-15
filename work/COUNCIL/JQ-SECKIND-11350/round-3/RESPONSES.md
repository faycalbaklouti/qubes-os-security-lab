# Round 3 responses (JQ-SECKIND-11350, prose)

## openai/gpt-6.3-astra
- B1, no reader-facing source for "every qube based on it". Accepted: in all three, "compromise the template and every qube based on it" now links to the project's own comment on this key directory, `arch-chroot-lite` lines 22-24 at `02f6d3b` (https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24): "Anyone with access to the files in it can compromise the built TemplateVM and all VMs based on it." That comment is about this exact key, so it fits better than QSB-122 (APT mirrors), which says the same for templates in general (lines 98-100). The clause stays outside "Shown".
- B2, the scope sentence requires the template to still be installed. Accepted in substance: "Only systems with a community Arch Linux template built since `f077e5e` (January 2021), or a qube created from one, are affected." #11350's first comment ("plus any clone or StandaloneVM derived from it") and #712 paragraph 2 ("templates, clones or StandaloneVMs that are already installed") name those qubes. Your wording ("The risk lasts while pacman trusts the leaked key ...") was not used: "the risk" is unspecific (W1), and the trust condition is what #712 fixes, not the scope.
- NB1, connect the mirror to the template. Accepted: "an attacker who controls one of the template's update mirrors" (one relative clause, plural because pacman lists several servers).
- NB2, "signed with" can attach to the repository. Accepted with a different construction that also meets Fable NB3: "installed, from a test repository with `SigLevel = Required`, a package signed with the copied key". "signed" now attaches to the package, the setting to the repository (as in #11350's body), and the sentence ends on the result.
- NB3, navigation in the PRs' "Shown". Accepted in the shorter direction Fable proposed: both PRs now carry one clause, "in QubesOS/qubes-issues#11350, pacman in the published R4.3 template installed ...". Each PR's own result was removed from "Shown" rather than kept: #83's block and #712's table show it right below (T6), and ben-grande asked for less repetition (https://github.com/QubesOS/qubes-core-agent-linux/pull/679, https://github.com/QubesOS/qubes-core-admin/pull/905).
- NB4, placement, terms, no heading or comment. No change needed.

## ai-gateway/gemini/gemini-4-neon
- NB1, #712 sentence 3 (W1, S6, W3). Resolved by removing that clause from "Shown" (see GPT NB3); #712's table keeps the result.
- NB2, #83 comma, asymmetry, "that template's key". Resolved: #83's "Shown" is the single #11350 clause, with a comma after the fronted reference and "the copied key", which points back to sentence 1.
- NB3, attachment of "signed with". Accepted (see GPT NB2).
- NB4, "the copied key" across sentence 2. Left as is, as you suggested: sentence 2 names no other key.
- NB5, self-built templates have no public RPM. Kept as an upper bound: "community" names the published templates; a self-built template is outside the mirror case described here.
- NB6, existing text outside the insertion. Out of scope for this insert-only edit; recorded as follow-ups in the lane SUMMARY.

## anthropic/claude-fable-5-2
- NB1, the hash alone does not say how common it is. Accepted: the hash links to the commit page (https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd, dated 4 January 2021; merged with qubes-builder-archlinux#52 on 6 January 2021) and the sentence adds "(January 2021)". #712 keeps `qubes-builder-archlinux` in front.
- NB2, second result in the PRs' "Shown". Accepted (see GPT NB3).
- NB3, #11350 "(`SigLevel = Required`)" hangs on the key and ends on a gloss. Accepted with the construction in GPT NB2: the setting now attaches to the repository and the sentence ends on the result.
- NB4, edit check. Accepted: title, body, labels and comments are re-fetched right before each PATCH (stop on any change since the 13:24 UTC snapshot), and each item is read back and diffed after it.
