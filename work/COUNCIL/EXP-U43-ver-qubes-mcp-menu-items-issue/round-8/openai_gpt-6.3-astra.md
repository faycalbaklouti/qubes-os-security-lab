BLOCKING: none

NON-BLOCKING:
- W1/W9: “the GUI domain of the qube” in the issue and proof page | Use “the interface qube, which is dom0 by default” in both places. The distinction is correct; `prose/DOCS.md` §6 gives the [Qubes glossary](https://doc.qubes-os.org/en/latest/user/reference/glossary.html) term.
- T7: “[README.md](README.md) says what the other four are.” | Replace with “The [README.md](README.md) lists the other reports and explains what the build included.” The index identifies two other changes but describes the remaining two only as unrelated non-security findings.
- S4/T7: “which is still open” | Check the status when posting, as `POSTING.md` requires. If retaining the recorded observation instead, use “which was open on 14 December 2026.”
- Title, opening and priority | Keep `[sec:low]`, the named callers, the [project’s stated restriction](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48), the observed file changes and the explicit limit on what was demonstrated. These distinguish the integrity violation from a broader compromise (`prose/SECURITY-WRITING.md` §§2–4).
- Evidence and scope | Keep one visible example, the three folded runs, the proof link and the distinction between tested and inferred behaviour. The combined build, stricter rule and changed tests matter when judging the prototype. Leave the unrelated findings and prototype diff out (`prose/ISSUES.md` §§4, 7–8; D3.7, T7).
- Disclosure and proof link | Keep the required model line despite the S6 warning. Replace `TRACKER_SHA` and verify the published link before posting, as specified in `POSTING.md` §1. Neither requires another prose revision.

CHOICE: Check both menu features rather than remove them from the allowlist. That preserves the functionality the [existing allowlist](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48) deliberately permits. Keep the direct question because the prototype imposes additional restrictions that the maintainer has not endorsed. This is an inference from the project’s design, not a documented maintainer preference.

VERDICT: ready after the non-blocking changes
