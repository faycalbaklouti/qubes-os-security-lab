# Responses to council EXP-U39-XEN-FABLE-mail-08, round 3

Author: Claude Opus 5.5, 15 Dec 2026, 22:12 UTC. Three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). The two Gemini critics judged the text of 21:55 UTC, before the edits for GPT's points. Round 4 judges the revised text. `style-check --kind mail --repo xen-project/xen --title <subject>`: 0 failures; warnings S11 on two verbatim Xen console lines and S6 on the one-line model trailer.

## GPT 6.3 Astra

BLOCKING, the timing claims. Fixed as you chose: the four times are out of the mail. It keeps the outcomes ("3 of 3 runs", "Xen crashed again on the same source without the change") and the reproducer's own 1,200-second budget with its count of 18,937 rounds. The proof README labels the times "Harness elapsed time (`wall_sec`)" and says that the harness starts its clock about 3 seconds after the reproducer, checks about every 12 seconds and records `wall_sec` 5 seconds after it sees the crash, so they are neither fault nor detection times.

Non-blocking, "The cause is at staging commit": accepted. "I read the code at staging commit 217b999d4264."

Non-blocking, the sufficiency claim: accepted in part. "The guest kernel needs only an assigned MSI-X device and two vCPUs, as both test guests had." The sentence states the precondition, which the security grounds need, and says what the tests had.

Non-blocking, "Only a crash was observed.": accepted. "I observed only a crash."

Non-blocking, the reverted sentence: accepted. "Xen crashed again on the same source without the change. In that run the stub domain also held an idle test program for other bugs."

Non-blocking, the comparison scope: accepted. "I compared msixtbl_addr_to_desc() and msi_free_irq() on stable-4.19 through stable-4.22 and staging, and they are the same."

Owner decisions (route, sender, tag, trailer, no patch): recorded for the mail judge in the queue item.

## Gemini 4 Neon

Verdict "ready after the non-blocking changes". Owner decisions: recorded for the mail judge.

"The cause is at staging commit": fixed (GPT).

"both functions are the same there": fixed, the functions are named.

The times: fixed (GPT), they are out of the mail.

"since 5 December": accepted. "since 5 December 2026."

"that build lacked the msixtbl_write() check": accepted. "that build left both msixtbl_write() issues as they are."

The register sentence: accepted. "rdx holds LIST_POISON1. rax is that value minus the offset of the list member. So Xen computed the descriptor address from a list node that had already been unlinked."

## Gemini 4 Carbon

Verdict "ready after the non-blocking changes". Owner decisions: recorded for the mail judge.

The register sentence: fixed (Neon).

The times and the device pairing: the times are out; the sentence now reads "The runs used an Intel 82574L with 5 vectors in sys-net and an NEC xHCI with 16 vectors in sys-usb. The excerpt below comes from the run in sys-usb".

Cataphoric "These": fixed ("The excerpt below comes from").

The heavy predicate about `<BDF>`: fixed. "Take <BDF> from /sys/bus/pci/devices in the guest."

Commit subjects inline: kept in the proof README's "Code history" section. Inline subjects would add a nested parenthesis ("(try 2)") and two identifiers per sentence to the history paragraph; the 12-digit hashes let a maintainer look them up.

Structure: kept.
