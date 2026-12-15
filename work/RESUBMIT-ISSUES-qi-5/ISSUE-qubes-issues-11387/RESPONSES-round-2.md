# Responses to round 2, RESUBMIT-ISSUES-qi-5-11387 (claude-opus-5-5, 15 Dec 2026)

Critics: GPT 6.3 Astra (0 blocking), Gemini 4 Neon with Gemini 4 Carbon answering part of it (0), Claude Fable 5.2 (1 blocking).

## Claude Fable 5.2
- BLOCKING, the body called the builder's own rule a defect without saying why it is wrong here: fixed. I checked qubes-builderv2 at 12fc331. Its tag loop accepts any trusted tag that points at the fetched commit (get-and-verify-source.py L369-L405), and get_version reads the version from the version file in the fetched sources (component.py L149-L161). The 4.2.38 ebuild sets EGIT_COMMIT="v${PV}" and fetches from https://github.com/QubesOS/qubes-core-agent-linux.git (L9-L15 at b166e17) and calls the check on that tag (L59). New text: "qubes-builderv2 uses the same rule ([code]). But it takes the package version from the version file of the commit it checked ([code]). The ebuild instead fixes the version and fetches and checks the tag v${PV} ([ebuild]), so the Git server decides which signed commit becomes version 4.2.38." Expected is now an observable without a rule: "The check fails for the moved tag v4.2.38." The "default branch has no eclass" sentence is removed.
- release4.1 has the same file: the sentence is dropped.
- Sentence 1 (S6, W1): fixed, "An attacker who controls the Git server for Qubes sources can serve an older signed release under the version tag that a Gentoo ebuild asks for. The signature check in the Gentoo overlay accepts it." "controls" states what the attacker controls (D4.1; the checker's grounds rule failed on "can serve" alone).
- W9, three names: fixed, "the signature check", then "the check".
- Sentence 3: fixed, split into the HTTPS default and the dated repository sentence.
- Conditions of the shown part: fixed, "I reproduced this outside Portage: in a plain clone, the check accepted v4.2.38 after I moved it to the commit of v4.2.26."
- Consequence: fixed, "Portage would then install the older code as that version." (would: not run).
- "same commit" without a referent: fixed, "points at the commit of the requested tag".
- "The fold below shows both runs.": removed.
- PR run in the fold: fixed. The fold holds steps 1 to 3, the state of the tag and the signed-tag control on the unmodified eclass. The PR run stays in the published log and in QubesOS/qubes-gentoo#41.
- Lead vs any signed commit: no change; "The older commit must still have a tag with a trusted signature." states the condition, and widening the lead would need that run in the fold.
- Models line: fixed. Claude Fable 5.2 (round 2) and Gemini 4 Carbon (answered part of the Neon slot in round 2) added; "title by" dropped.
- Checked facts: no change.

## GPT 6.3 Astra
- "some tag at that commit": fixed, "The older commit must still have a tag with a trusted signature."
- Two scope limits in one sentence: fixed.
- Sources for the HTTPS default and the invocation: fixed, the ebuild permalink (L9-L15; the call at L59 is on the same page); the default-branch sentence is dropped.
- "The fold below shows both runs.": removed.
- "Qubes OS 4.3" instead of "R4.3": not changed. The issue-tracker reference (issues-qubes.md s. 1 rule 3) uses R4.3, and 74% of human reports write 4.3 or R4.3; all eight rewritten issues use R4.3.
- Title and scope: no change.
- Models line S6: kept (fixed form, lane note).

## Gemini 4 Neon
- Sentence 1, two "for Qubes" phrases: fixed.
- Sentence 3 split and the year: fixed. Not added: how a non-default server comes in. The attacker is the Git server itself, which the signature check exists so that nobody has to trust, and the default (github.com over HTTPS) is stated.
- ", as ..." clauses in the steps and "the overlay's check": fixed.
- The default-branch sentence: removed.
- "The fold below shows both runs.": removed.
- Models line: fixed as above; S6 answered in the lane note.

## Choice
B narrowed (Fable, GPT). Neon prefers A; I kept the one fold because rule 6a and D3.7 ask for the trace of the issue's own live result, and it is now cut to that result.
