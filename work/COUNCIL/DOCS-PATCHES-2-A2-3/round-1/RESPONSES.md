# Round 1 responses, DOCS-PATCHES-2-A2-3 (final-completion, full-tcb, frontiers)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 open reader points.

The cut texts were taken as the author's text. The changes made after that, each with its reason:

| Page | Cut | Response |
|---|---|---|
| final-completion | Deletion of "These are the last patches of the audit." | Accepted (the title says it). The lead then opened with the review process, so the paragraph with the most important patches moved first and the review paragraph after it; its semicolon split for style-check. |
| final-completion | "Tracker only, not sent" became "Tracker only" for `03` | Rejected: `04` and the base page say "Tracker only, not sent", and the state should read the same for both. |
| frontiers | The lead became a sentence about the audit, not the patches | Partly rejected: now "These 20 patch series fix bugs in 12 Qubes OS 4.3 and Whonix/Kicksecure repositories audited for the first time, and in newly audited parts of ..." The second paragraph's six short sentences were joined into three, with the links in parentheses. |
| frontiers | "Later patches that stack on top of this folder are in" became "See" | Accepted; the heading "Patches that stack on this folder" says it. |
| full-tcb | The lead lost the split-gpg2 signing-prompt bypass and the Mirage firewall fix | Rejected: the most important fix is named first (tracker rule). Restored in the same two sentences. |
| full-tcb | "The rest was not sent" became "The rest was unsent because" | Rejected as awkward; now "The rest wasn't sent: it reads only trusted input from dom0." |

The other cuts were accepted. Reader answers: no blocking point. Answer 6 sentences were kept: they carry the audit scope numbers, the CI result at publication, the GRUB mail details and the AI disclosure.
