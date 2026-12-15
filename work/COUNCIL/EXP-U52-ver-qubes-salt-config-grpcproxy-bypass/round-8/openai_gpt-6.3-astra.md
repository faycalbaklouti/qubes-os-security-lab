BLOCKING: none

NON-BLOCKING:
- Test-policy wording (T7) | Keep “with rules from both Qubes Air policies” in both documents. It describes the partial selection without implying that the live test used either complete policy. [SECURITY-WRITING.md, sections 3–4](inputs/prose/SECURITY-WRITING.md)
- Evidence scope (W4, T7) | In the proof index, replace “makes the same decisions as the hand-written test policy” with “agrees with the hand-written test policy on the cases compared.” The existing wording can suggest equivalence beyond the recorded comparisons. [DOCS.md, section 7](inputs/prose/DOCS.md)
- Title, opening and priority | Keep the caller as the subject, the effect before the mechanism, the default configuration limits and the existing priority tag. The additional qualification matters more than a shorter opening. [ISSUES.md, sections 3 and 7](inputs/prose/ISSUES.md)
- Scope and omissions | Keep the distinction between the test listener and a running desktop. Leave untested services and the separate SSH report out of the visible explanation. Retain the negative results that limit the claim. [SECURITY-WRITING.md, section 4](inputs/prose/SECURITY-WRITING.md)
- Evidence placement | Keep one visible example, the expected and observed results, the source references and the three separate folds. The folds preserve the record without forcing readers through every run. Keep the setup details and secondary comparisons in the linked proof. [ISSUES.md, section 4](inputs/prose/ISSUES.md)
- Sentence structure (S2) | “Deleting the allow rules on lines 160-162 closes the bypass, and the deny on line 165 stays.” The subject delays the verb. Shorten to “The proposed change removes lines 160-162 and keeps the deny on line 165.”
- Pronoun and passive voice (W7, S3) | Keep “It can also reach” and “The default configuration isn't affected.” The preceding sentence identifies the qube, and the default configuration is the topic of the second sentence. Neither checker notice needs a rewrite.
- Disclosure (S6) | Retain the complete model attribution and final disclosure. Record the warning as an exception for the required attribution line. The remaining W1–W10, S1–S11 and T1–T7 checks raise no further prose objections. [PRS.md, section 7](inputs/prose/PRS.md)
- Posting prerequisites | `TRACKER_SHA` is an intentional staging token under [POSTING.md, item 1](inputs/POSTING.md). The public link and final style check remain unverified. The supplied checker report applies to the draft.

CHOICE: 1A, 2A, 3A and 4A. Prefer one issue per owning repository, plain paragraphs and a direct PR question over a combined report or an implementation plan written for the maintainer. The paired [qubes-air PR 90](https://github.com/slchris/qubes-air/pull/90) and [qubes-salt-config PR 3](https://github.com/slchris/qubes-salt-config/pull/3) are the precedents cited in the supplied plan. They support that choice by analogy, not as an explicit maintainer requirement. This verdict covers the supplied prose and evidence descriptions, not independent technical verification.

VERDICT: ready after the non-blocking changes
