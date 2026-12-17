# Round 2 (prose, docs.patch): responses

Critics: GPT 6.3 Astra, cut pass (19 cuts) and reader (0 open points). Author: Claude Opus 5.5. RESULT: clean.

## Cuts

All 19 cuts were taken as the text, except two that removed a required fact, which are restored:

- "How it was proven": the cut dropped "Live". Restored as "Live: the same scripted test ran on Qubes OS 4.3.2 twice, on bare metal and in a KVM virtual machine." The evidence tier has to stay visible (workspace rule: evidence tiers stay distinct).
- The sentence under the trial table about the popups-disabled rows: restored in a shorter form, "With popups disabled, the approvals in the third row were of a prompt in plain view." The reader's point 5c shows that the table is misread without it.

Two cuts left a double space or a trailing space in the text; both were removed.

## Reader, answer 6 (sentences a reader would skim)

- "So the qube gets past the user's decision in the prompt." Kept: it is the boundary of the security grounds, which a `sec` item must state.
- "The audit rated it `sec:low`, and its second check raised it to `sec:mid` ..." Deleted from the advisory. The notes page keeps the tag change ("What the second check changed"), and the classification row now states the evidence behind the rating (point 5b).
- "An interface qube was once called a GUI domain." Deleted.
- "The red qube played the attacker and the black qube the target." Deleted.
- "Where the two differ, the second check stands." Deleted.
- "Only linked records are public." Deleted; the notes page says it once, in its third paragraph.
- "KSM merges identical memory pages without changing window focus or stacking." Kept: the workspace rule asks every record to state KSM where a test ran and to keep KSM-affected tests off KSM; this sentence is why the run with KSM on at the host still counts.
- The `Models used:` lines: kept, the disclosure always stays.

## Reader, answer 5 (what to check before merging)

- 5a, the 10 of 10 claim: the grounds now say it comes from the run in a virtual machine ("In its run in a virtual machine, Enter approved ..."); the bare-metal run's 8 measured trials and 2 checker crashes stay under the table.
- 5b, evidence behind the rating: the classification row now says "Of the rules that ship with Qubes OS, the sys-usb rules weren't tested, and the one run through a Whonix rule isn't published."
- 5c, the workaround and the 5 approvals: answered by the restored sentence under the table; the Workaround section already says the prompt then opens "in plain view".

## Reader, answer 7 (no Testing and verification fold)

Not applicable: that fold is the PR-body rule D2.6. These are standalone tracker pages, as the round-1 critic also noted; "How it was proven", the trial table and the linked proof carry the verification.
