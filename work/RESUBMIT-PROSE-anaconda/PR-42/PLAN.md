# Plan: new body for QubesOS/qubes-anaconda#42

Author of the text: Claude Opus 5.5 (writer gate: Fable 5.2 unavailable at the start of this lane). Sources: `RESUBMIT-CODE-anaconda/PR-42/FACTS.md`, the final commit f779c62 (tree 28bbc58b), the published proof (tracker 8c83b9b), the 12 Dec record (tracker 7791020), `RESUBMIT-ATTRIB/attribution.json`.

## Problem

The body on GitHub describes a post-script loop and a container run that no longer exist; the revision deletes the post-script and makes the profile's key list the only importer. The new text has to give a busy maintainer the security grounds, the cause, the change and the proof in a few short paragraphs, with the full traces folded.

## Facts placed (V visible, F fold, P proof page, X dropped)

- V: symptom (two extra keys in a fresh R4.3 dom0); grounds (compromised UpdateVM, can't sign, can only offer packages Qubes already signed with those keys, every R4.3.2 ISO install, what was shown on 14 and 12 Dec); cause (second importer globs `/etc/pki/rpm-gpg`, where qubes-release puts the two key files for other purposes); change (profile list gains the unstable key, post-script removed); why not qubes-release only (#8632 came back through the glob); the one behaviour change beyond the keys (a custom kickstart's `%post` key file is no longer imported); verification sentence + 3-row table + proof link; first boot as one clause; one limitation (no devel ISO install, container run instead); relation to qubes-core-admin-linux#254 and qubes-release#38 in one sentence; issue line without `Fixes`.
- F: the six folds of `traces.md` exactly as published (before, before from `main`, after, devel container, CI build, first boot).
- P: `$releasever` handling and the devel failed import (also in the commit message), qvm-template's own key files (commit message), the earlier first-boot run, build deviations from CI (podman, `/etc/shadow`), opt-in devel repository package, KVM parameters.
- X: lab details, KSM, history of the PR, the old container table, the throwaway kickstart secrets.

## Options

1. Minimal (about 100 visible words): first sentence, grounds, "see the commit message", one verification sentence with the link, folds, trailers. Closest to the repository's median (13 words; maintainers point to the patch text, `#28`). Risk: a sec item from an outside contributor with no cause or design reason visible; the #254 relation would be missing, which push.md asks for.
2. Medium (about 220 visible words): option 1 plus one cause sentence, one change sentence, one design reason, the behaviour change, the 3-row table, one limitation and the #254/#38 sentence. Every sentence answers a question a reviewer would ask; the rest stays in the commit message and the folds.
3. Full (about 450 visible words): everything in FACTS.md visible, as in the current body (523 visible words). The repository guide flags the current #42 and #43 bodies as about 35 times the median and lists "400+ word PR essays when the patch commit message already explains the change" under Avoid.

## Maintainers' preference, with evidence

- Repository guide `qubes-anaconda.md` section 6: merged PR bodies median 13 visible words, external contributors median 91 (p75 164.5), no folds or headings; maintainers defer to the patch description (`#28`, "See patch description for details").
- Section 8 (Avoid): "Writing 400+ word PR essays when the patch commit message already explains the change."
- marmarek on qubes-core-admin-linux#254 (12 Dec): "For this and other qubes-dom0-update issues I would prefer another solution" (keyring of the enabled repositories). So the text must place #42 next to #254 and not read as a competing fix.
- The user's rules: security grounds in the first lines, full traces folded, model line, `Written with AI assistance.` last.

## Choice

Option 2, kept as short as the four grounds allow: plain paragraphs, no headings, the 3-row table as the one example, the six folds unchanged, then `Related to QubesOS/qubes-issues#11404`, the model line and the disclosure. No `Fixes`: existing installs keep the keys until qubes-release#38. No title file: the kind stays `sec`; push.md step 6 already sets the title to the commit subject plus the tag.

## Model line (sources in the queue item's `model_line_sources`)

`Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon and Claude Fable 5.2, with Claude Opus 5.5 and Claude Fable 5.1 for parts of the first boot, patch by Claude Fable 5.2, review by <code council and prose council critics>, text by Claude Opus 5.5.`

Open question for the critics: the replaced first commit (Gemini 4 Carbon and Claude Opus 5.5) keeps none of its lines in the branch. Plan: name only the patch that ships, as the code lane's FACTS.md and the proof README do.
