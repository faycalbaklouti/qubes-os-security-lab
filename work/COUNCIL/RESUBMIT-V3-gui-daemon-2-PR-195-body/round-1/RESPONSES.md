# Responses, council RESUBMIT-V3-gui-daemon-2-PR-195-body, round 1 (prose, cut-only with reader)

Author of the draft: Claude Opus 5.5 through prose_writer.py (clean context, from FACTS.md, the final diff and three merged maintainer PR bodies). Before the round this lane moved the `Fixes` line below the folds and added the disclosure sentence. Critic: GPT 6.3 Astra (cut and reader), RESULT clean.

The final body (`PR-195/body.md`) is the round's `cut-body.md` with these changes after the cut:

| Change after the cut | Why |
|---|---|
| Deleted "dom0 still gets this subpackage through `Requires: (qubes-gui-daemon-selinux if selinux-policy)`, so semodule rejects the whole module there." | The reader skimmed it (answer 6); it holds no security ground, behaviour change or untested case. |
| Deleted "The module then installs in dom0." | The reader skimmed it (answer 6); it repeats the testing fold. |
| Kept the disclosure sentence, corrected after the round | The reader skimmed it too, but it always stays. This lane wrote it (not the writer) and corrected its first clause after the round: the bug was reported by users (QubesOS/qubes-issues#10373), not found by AI agents. It now reads "Users reported the bug, and AI agents wrote the patch and this text and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand." |
| Removed trailing spaces left by two cuts | Whitespace only. |

No fact was restored. The policy identity with `qubes-misc` (a cut removed it from the visible text) stays in the testing fold, which answers the reader's question 7.

Checker on the final body: `style-check --kind pr-body`: 0 failures, 2 warnings. `lead`: the first sentence names the package `qubes-gui-daemon-selinux`, which is what users see in the error, so it stays. `W11`: the change sentence names `filetrans_pattern`, `optional` and `require`, the exact policy constructs moved; a reviewer needs them.
