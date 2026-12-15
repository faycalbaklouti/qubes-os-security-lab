BLOCKING: none

NON-BLOCKING:
- The three round 8 corrections resolve the objections. The README distinguishes installation-wide anonymous mode from an anonymous project, the create rule now has a short subject (S2), and A8 explicitly permits reads while restricting writes (T7). | Keep all three corrections. ([github.com](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md))
- “So that setup isn't affected” (W4, T7) could mean the behaviour itself is absent from the walkthrough. The distinction concerns its additional effect. | Replace with “so the clone adds no network reach in that setup.” This follows `SECURITY-WRITING.md` §4.
- “KSM was off (`ksm_run=0`), so memory pages were not merged” (`proof-index.md`, T7). The setting stops scanning but preserves previously merged pages. | Replace with “KSM was off (`ksm_run=0`).” ([docs.kernel.org](https://docs.kernel.org/admin-guide/mm/ksm.html))
- The symptom title, opening, configuration limits, single example, distinction between observation and expectation, and direct design question follow `ISSUES.md` §§3–4 and 7. The project explicitly invites design questions through GitHub issues. | Keep the separate issue and question. Leave the unrelated findings and prototype diff out. ([github.com](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/OPEN_QUESTIONS.md))
- The visible result, folded runs, proof link and disclosure serve different purposes. The S6 warning concerns the required model attribution; the S3 informational finding concerns a sentence whose subject is already the topic. | Keep the attribution intact. Resolve `TRACKER_SHA` and check the public proof link as prescribed in `POSTING.md` before posting.

CHOICE: The second option for ordinary projects, with the stated exception for anonymous projects. It preserves cloning without granting the clone an unlisted network. The project's documented treatment of a retained former lead provides the closest precedent. The maintainer's preference for this specific case remains unconfirmed. ([github.com](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md))

VERDICT: ready after the non-blocking changes
