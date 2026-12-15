BLOCKING: none

NON-BLOCKING:
- Advisory, line 27 (T2, T3): “That is a separate bug, and it is why dom0 showed no pending update for the template in drop 1.” The preceding sentence already establishes drop 1. | “Because of this separate bug, dom0 showed no pending update for the template.” This preserves the observed scope without repeating the release, consistent with `prose/DOCS.md` §7 ([qubes-doc#1676](https://github.com/QubesOS/qubes-doc/pull/1676)).

CHOICE: Keep all four round 11 corrections and the updated reviewer credits. The past tense confines the missing notification to drop 1. “Repeat the check” identifies the command across the code block (W7). The disposable exception matches both the available Linux source and the packaged `qubes-sysinit.sh` defaults, although I could not resolve the cited commit `4f3a093e` locally. “Paths” covers all three refusals, including the write through a received link (`first-run-14-filecopy.log:79–85`). These choices favor accuracy over brevity (`prose/DOCS.md` §§4, 6–7; [qubes-doc#1765](https://github.com/QubesOS/qubes-doc/pull/1765)).

The round 11 answers hold. Retain the IPv6 source qualification and its pointer because the image log alone does not establish the filtering behavior. Keep the directory names and check tokens despite W11 so readers know what the scripts delete and which results to inspect. Carbon supplied a valid round 11 review, and all 12 final pages credit it. All 12 passed `style-check --kind issue`; the only warnings were the required disclosure lines (S6) and the two documented W11 cases.

Keep the existing community advisory placement, security classification, separate drop 2 evidence, correction table, visible decisive excerpts, linked shared logs, narrow tables and explicitly untested proposals. They preserve the distinction between exposure and demonstrated exploitation without duplicating the evidence (`prose/SECURITY-WRITING.md` §§2–6; [qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350), [qubes-doc#1712](https://github.com/QubesOS/qubes-doc/pull/1712)). The PR-only testing spoiler rule does not apply to these tracker pages.

VERDICT: ready
