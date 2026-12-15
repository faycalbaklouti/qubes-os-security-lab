BLOCKING: none

NON-BLOCKING:
- W3, S6: “with this input on standard input” repeats the same noun in both examples. | Replace both occurrences with “with the following JSON on standard input:”.
- T1, T7: The title, `[sec:low]` tag and opening distinguish the demonstrated integrity violation from code execution. The revised permission and file-access statements match the evidence. | Keep them. The project's stated boundary supports the classification, and `SECURITY-WRITING.md` §§2–4 supports the limits. ([github.com](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py))
- W4, S4, T7: The distinction between tested `menu-items` and inferred `default-menu-items` behaviour matters more than shortening the explanation. | Keep the separate qualification and source link (`ISSUES.md` §§4, 7–8).
- T2, T3: One visible example, three folded runs and a separate proof page balance readability against independent verification. The combined prototype, changed tests and stricter rule are material limitations. | Keep them. The linked Qubes proposal remains open and deliberately accepts some names the prototype rejects. ([github.com](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84))
- S6: The checker flags “Models used: finding by Gemini 4 Neon…” | Keep the required disclosure intact. Record the warning as an intentional exception under D2.1. Replace `TRACKER_SHA` and check the published link as specified in `POSTING.md` §1.

CHOICE: Check both menu features rather than remove them. This preserves legitimate menu configuration while enforcing the project's stated boundary. Keep the direct question and leave the exact validation rule open. The repository explicitly invites design questions through GitHub issues; the preference for validation is my inference from its existing allowlist, not a recorded maintainer decision. ([github.com](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/OPEN_QUESTIONS.md))

VERDICT: ready after the non-blocking changes
