BLOCKING: none

NON-BLOCKING:
- T7: “so it reaches the PNG files that the dom0 user can write” suggests that write permission alone determines which files are reachable. The proof page also notes that paths containing spaces cannot be named. | Replace with “so it can recolour only PNGs that the dom0 user can write.” This keeps the permission limit precise, as `SECURITY-WRITING.md` §4 recommends.
- T7: “Neither run demonstrated code execution.” The proof index describes both calls as part of one baseline run. | Use “Neither call demonstrated code execution.” in the issue and proof page.
- The title, security grounds, observed effect, Admin API permission requirement and distinction between tested and inferred behaviour follow `ISSUES.md` §§3–4, 7 and `SECURITY-WRITING.md` §§2–4. The [project’s allowlist rationale](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48) supports the expected behaviour. | Keep these choices.
- The visible example, source links, three folded traces and separate proof page balance readability against reproducibility. The combined prototype and its stricter rule are identified without presenting it as a finished fix. | Keep this structure. Retain the required model disclosure despite the S6 warning. Substitute the published proof commit as specified in `POSTING.md`.

CHOICE: Check both menu features rather than remove them. The [existing allowlist](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48) suggests the project intends to support menu configuration. Validation preserves that functionality; removal would withdraw it. This is an inference, not a documented maintainer preference. Keep the direct question and leave the exact validation rule open.

VERDICT: ready after the non-blocking changes
