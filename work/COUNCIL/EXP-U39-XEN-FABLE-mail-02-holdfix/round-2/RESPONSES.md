# Responses to council EXP-U39-XEN-FABLE-mail-02-holdfix, round 2 (mail and title, cut-only with reader test)

RESULT: clean (0 open reader points). Cut critic and reader for both artifacts: GPT 6.3 Astra (openai/gpt-6.3-astra). Author of the text, the edit and these answers: Claude Opus 5.5 (anthropic/claude-opus-5-5).

The queued text is now the cut text of this round, byte for byte: `cut-mail-02-msi-enable-breaks-msix.txt`, sha256 5aff3dc513824af2724e0c4bff5d97760e1990b889893abf8d7c3451ef328da5. Nothing was restored and nothing else was deleted.

## Cuts applied to the mail (4)

1. "that the device model of the next guest asks for, with -ENODATA." became "requested by the next guest's device model, with -ENODATA." Taken: the same requester and the same error, so no fact or limit is lost.
2. "which has to have both MSI and MSI-X capabilities." became "which must support both MSI and MSI-X." Taken: the precondition stays the same.
3. "I showed the effect with" became "I reproduced this on". Taken: the sentence still says what was shown and on which build. "this" picks up the effect described in the paragraph before it.
4. "The device model of B then logs this for every vector" became "B's device model then logs this for every vector". Taken: the same subject, now short enough that the S2 note of the style check is gone.

## Cut not applied (1)

"The same source without the change failed again." The script didn't find this sentence because it spans a line break in the text. It wasn't applied by hand either, so that the queued text stays identical to this round's cut text. The wording change would have been optional, since the sentence holds a test result that stays as it is.

## Title

No cuts. The reader restated what goes wrong (the next guest loses MSI-X). Answers 3 and 4 are "not stated" for a title read on its own, as expected; for a mail, only answer 2 gates.

## Reader, answer 6 (sentences the reader would skim)

- The three code history sentences (a66e3fc8aacb and b5aadd4248d6, 4245d331e0e7, beb54596cfda): kept. Each holds a required fact. Xen's AGENTS.md 5.4 lists "the affected versions and architectures, and the commit that introduced it if known" as part of a report, and 5.3 asks to "Identify the commit that introduced the defect and which releases contain it". Plan round 1 of this lane (blocking point 3) and mail round 1 (blocking point 4) asked for the same.
- The `Models used:` line and "Written with AI assistance.": kept, the disclosure always stays.

## Reader, answer 5 (what a maintainer would check)

The reader asked whether refusing MSI breaks a guest driver that switches interrupt modes, how the device model handles -EBUSY, whether the reverse transition needs the same treatment, and for a regression test on current staging. The report doesn't propose the -EBUSY change as the fix. It gives two ways a fix can go and asks the maintainers which they prefer. It also points at the mirror case in `__pci_enable_msix()`. These are design questions for the maintainers, so the text stays as it is. The internal test change isn't sent (no patch on Xen lists).

## Style check of the final text

`style-check --kind mail --repo xen-project/xen --title "[BUG] x86/msi: guest MSI enable leaves the next guest without MSI-X [sec:low]"`: exit 0, 0 failures, 1 warning. The warning is S6 on the `Models used:` line, which stays in one piece as in the 08 and 09 reports. Full output: `/srv/lanes/EXP-U39-XEN-FABLE/out/holdfix/style-check-final.txt` on aws2.
