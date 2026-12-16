# Responses, council RESUBMIT-V3-video-companion-2-PR-49-body round 1 (prose, cut-only plus reader)

Author: Claude Opus 5.5 (arrangement of the prose_writer.py draft, which Claude Opus 5.5 wrote in a clean context). Critic: GPT 6.3 Astra, `RESULT: clean`, 0 open reader points. The final texts are `PR-49/body.md` and `PR-49/title.txt`.

## Cuts

All 14 cuts in `body-r1.md` are taken. The title had no cuts.

## Restored after the cut, and other changes

1. Restored "Without them, a 60-digit USB parent breaks the listing too." after "The length bounds keep the USB extension's QubesDB path below 64 bytes." Without it, the testing fold's "all four malformed entries" doesn't match the three values in the visible text. It is also the behaviour that justifies the bounds (stock: `qubesdb.Error`, `t49.log`).
2. Restored "which this change doesn't touch" after "This also prevented re-running the attach tests (`test_021`, `test_022`)". A reviewer would assume attaching was tested, and the clause says why skipping it doesn't change the merge decision.
3. Whitespace only: removed the double space the cut left after "below 64 bytes." and a trailing space after "Valid formats stay listed."

## Reader points

- Answer 5 (does the validation accept every USB name the udev handler can produce, including devices behind hubs): the pattern takes a bus number of 1 or 2 digits and up to six port numbers of up to 3 digits separated by dots, which covers the kernel's USB names (`"%d-%s"`, bus below 64, `devpath` of at most 15 characters). That is why `usb:1-1.4` style hub names match. This is a code fact, not a test result, so it isn't added to the body.
- Answer 6 (the disclosure would be skimmed): the disclosure sentence always stays.
- Answer 7 (which cases ran through `qvm-device` live and which only in-process): the testing fold already says it. The listing cases ran live through `qvm-device webcam list`, and the new test ran in-process. No change.
- Title reader: the title is the fix commit's subject plus the tag, as the repository's guide and D2.1 ask; the body carries the failure. No change.

`style-check --kind pr-body` on `body.md` with the title: 0 failures, 2 warnings. The lead names `qvm-device webcam list` because that command is the symptom. S6 fires on the disclosure, which has to be one sentence.
