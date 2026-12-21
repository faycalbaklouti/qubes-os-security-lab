# DOCS-REFRESH-20261221-0343, round 2: responses

Author: Claude Opus 5.5. Critic (cut and reader): GPT 6.3 Astra. Result: clean, 0 open reader points. `git diff --shortstat` before and after the round: 14 files changed, 56 insertions(+), 42 deletions(-) both times (all changes were inside existing lines).

## Cuts

All 7 cuts taken as written:

1. README 20 Dec, first paragraph: "That evening, the stable R4.3 dom0 repository, `current`, got kernels ... with the fixes for QSB-129, QSB-130 and QSB-131."
2. README 20 Dec, #282 paragraph: "The fixed `qubes-vm-gui` 4.3.22-1 reached R4.3 `current-testing` at 23:28 UTC."
3. Advisory 37: "On 9 December 2026, Jan Beulich's commit `867580e` on Xen staging fixed the FEMMS crash that patch `0006` addresses."
4. Advisory 45: "... lists XSA-549 as not affecting Qubes OS security because Qubes doesn't count a host crash alone as a security issue."
5. WORKAROUNDS "Install the official updates first": "On 21 December 2026, GUI daemon 4.3.21 (QSB-132) was still only in `security-testing` and `current-testing`."
6. WORKAROUNDS §0E: "... reached dom0 `current-testing` on 15 December 2026 and `current` on 20 December 2026."
7. #11425 proof page: "These results predate the upload. No update was tested with 4.3.22-1."

## Reader questions (answer 5)

- "Check the linked release records against all three kernel series, including the VM kernel packages." Checked before writing: the dom0 `current` listing of about 03:50 UTC has kernel, kernel-qubes-vm, kernel-latest, kernel-latest-qubes-vm, kernel-612 and kernel-612-qubes-vm at 6.18.68-1, 7.3.9-1 and 6.12.122-1, and updates-status#7107, #7108 and #7109 say "Package for host was uploaded to stable repository" at 23:11:07, 23:19:00 and 23:25:08 UTC (NOTES.md).
- "Should the testing-repository command at the top of WORKAROUNDS.md say it's needed only for QSB-132?" No edit: the sentence just before it now names GUI daemon 4.3.21 (QSB-132) as the only update still in the testing repositories, so "the update" in the next sentence refers to it.
- "Does the new Arch package actually let a template update after removing `IgnorePkg`?" Not tested by this audit. The README, WORKAROUNDS §26 and the #11425 proof page say so. Listed as a follow-up for the orchestrator.

## Sentences the reader would skim (answer 6)

- README: "Until then these fixes were only in the testing repositories ([section 1a](...))." Deleted; the section 1a link moved to the end of the sentence before it.
- 01-HIGH and 06-MEDIUM: "Until then the fixed kernels were only in security-testing and current-testing." Deleted on both pages.
- Folder 01 index rows 01 and 06: "Since 20 December 2026 the stable repository has fixed kernels in all three series, such as `6.18.68-1`." Kept: the index tracks fix status ("Fix status is as of 21 December 2026"), and this is the status that changed.
- UPSTREAM-STATUS list of GitHub check times: kept, it dates the page's claims; a rewrite of the opening is a follow-up.
- The model line of 80 and 81: kept, the disclosure is required.

## Answer 7

Not applicable: tracker documentation has no Testing and verification fold.

Because the answer-6 deletions changed the text after this round, round 3 reviews the final text.
