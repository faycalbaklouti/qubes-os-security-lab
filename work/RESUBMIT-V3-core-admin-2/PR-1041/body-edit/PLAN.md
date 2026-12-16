# PLAN: minimal body edit of QubesOS/qubes-core-admin#1041 (item RESUBMIT-V3-core-admin-2-PR-1041, kind pr-body-edit)

skills loaded: qubes-description-quality (D3.8, D4.9 read), clear-human-communication rules from AGENTS.md, 2026-12-16T07:25Z. Writer: Claude Opus 5.5.

## Why
- The PR is tagged `[bug:low]`, but its body still argues a security kind: "Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change." The user flagged this on the PR (comment 7753553696, 15 Dec 23:39 UTC). D4.9: a `bug` item carries no security-grounds paragraph.
- The body ends with the old `Models used: ...` line plus a bare `Written with AI assistance.` The current form is one sentence, `Written with AI assistance: <what the AI did and what was checked by hand>.`, and the model list belongs on the proof page.

## Constraints (orchestrator decision 2026-12-16T06:33Z)
- No code change, no push to the branch, no close: ben-grande's inline request (don't write in `pre-set`) waits for his answer to our 15 Dec question.
- Every line ben-grande quoted in his review stays byte for byte (D3.8), and nothing else is rewritten. He quoted paragraphs 1 to 4 of the visible text.
- The earlier rework (full new body by prose_writer.py) was held because it rewrote those quoted paragraphs. It is dropped.

## Options
1. Remove the whole security-grounds paragraph (paragraph 2). Breaks paragraph 4 ("Without this commit, the call above succeeds"), whose "the call above" is the `qubes.GetDate` call in paragraph 2, and removes four quoted sentences that aren't security grounds.
2. Remove only the sentence "Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change." The rest of paragraph 2 is the reproduction (what happened and on which release), which a bug report needs; "it" in "I reproduced it" then points to the bug in paragraph 1. **Chosen.**
3. Also remove "The test showed no Tor bypass, IP address leak or code execution." It is a limit of the observed effect, not a security argument, and ben-grande quoted it, so it stays.

The one quoted sentence that goes is the flagged one itself. That conflict can't be avoided: the user asked for its removal, and ben-grande's review keeps its own copy of the quote, so his reply ("Well, yes, it can call...") still reads in context.

## The edit (diff against the live body, snapshot 2026-12-16T06:16Z)
- Paragraph 2: drop the first sentence, nothing else in it changes.
- Footer: replace the `Models used: ...` line and `Written with AI assistance.` with:
  `Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.4.1 (development) in a virtual machine and in a container, with no check by hand.`
  (true: the finding lanes and the patch lane were AI; the live runs were in a KVM VM running Qubes OS 4.4.1, the unit tests in a Fedora 41 container; nobody checked by hand. This sentence already passed the prose round of the earlier rework.)
- Not changed: title, testing folds, proof links (tracker commit 9f1cb76), `Fixes QubesOS/qubes-issues#11418`.

## Known gaps left on purpose (for the orchestrator, not this edit)
- The body still has the testing narration as visible text (paragraph 4) and the long verbatim folds, not the 15 Dec layout. Paragraph 4 is quoted by ben-grande, and the orchestrator asked for nothing else to change. The full layout comes with any code revision after his answer.
- The "Full record" link points to the proof README at 9f1cb76, which still uses the "compromised qube" framing. The corrected README was published at e6bda377 by the earlier rework. Repointing the links would rewrite five link lines that ben-grande didn't quote; left for the orchestrator to allow.

## Next steps
1. Plan round (`council.py --kind plan`) on this file with the edited body and the diff as context.
2. Cut-only prose round (`--kind prose`) on the edited body under item RESUBMIT-V3-core-admin-2-PR-1041-body.
3. style-check `--kind pr-body`, then update the queue item in place as `pr-body-edit`.
