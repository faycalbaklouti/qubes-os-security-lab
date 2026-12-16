# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 23 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With Qubes Video Companion installed in dom0, `qvm-device webcam list` fails when any qube that offers webcams has a malformed webcam entry in its QubesDB. One bad entry is enough to break the whole listing, and qubesd logs an unhandled exception each time." WITH "With Qubes Video Companion installed in dom0, one malformed QubesDB entry in any webcam qube breaks `qvm-device webcam list`. qubesd logs an unhandled exception each time."
- REPLACE "Three entries do this: a `parent` that points to the device itself, a `parent` without a colon, and non-ASCII bytes in a format." WITH "Any of these triggers it: a self-referencing `parent`, a `parent` without a colon, or non-ASCII bytes in a format."
- REPLACE "In a terminal of any running qube, as root:" WITH "In any running qube's terminal, as root:"
- REPLACE "The webcams are listed, including the bad entry, and qubesd only logs a warning about its parent." WITH "The command lists all webcams, including the affected one. qubesd only warns about its parent."
- REPLACE "(the format is decoded at L169 of the same file)." WITH "(format decoding at L169)."
- REPLACE "I only tested listing, without a real webcam and without an attach." WITH "I tested only listing, without a real webcam or an attach."
- REPLACE "The journal has 23 tracebacks like this one." WITH "The journal shows 23 such tracebacks."

### Reader

1. With Qubes Video Companion installed in dom0, one qube can break webcam listing for the whole system by publishing malformed device metadata. The linked fix lets qubesd ignore the bad metadata and continue listing webcams.

2. Users running `qvm-device webcam list` in dom0 get a misleading device-type or permissions error and no webcam list. A malformed parent or format entry in just one qube is enough. qubesd logs an unhandled exception on every attempt.

3. The fix skips malformed entries with a warning and accepts only `usb:<id>` or `pci:<id>` as a parent. The affected webcam remains visible.

4. The current code splits and looks up the parent without validating it. Restricting parent types prevents a webcam from referring to itself. Why USB and PCI are the only valid parent types is not stated.

5. I'd check whether any supported webcam has another parent type, whether a bad format leaves the other formats usable, and whether a real webcam still attaches correctly. The report explicitly limits testing to listing. I'd also check what the fourth test case covers, since the summary names three triggers.

6. I would have skimmed these two sentences:
   - “Proof, with all four cases before and after the fix on Qubes OS 4.3.2: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/901b079b0f6b64c76f99fff7d758485fe2fc704a/proofs/QubesOS__qubes-video-companion__49/README.md”
   - “Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text; no person checked the results by hand.”

7. There is no “Testing and verification” section here. I'd open the linked proof before merging to check the four cases and confirm that valid webcams remain visible alongside the malformed entry.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11381/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "a malformed webcam entry" WITH "a malformed entry"

### Reader

1. This reports a bug in `qvm-device webcam list`. A malformed entry causes the listing command to fail.

2. Users trying to list webcams encounter a command failure when an entry is malformed.

3. Not stated.

4. Not stated.

5. What makes an entry malformed? Does the fix still list valid webcams and tell the user which entry failed?

6. None. I read the entire title.

7. Yes. I’d want to see the original failure and confirm that valid webcams still appear alongside a malformed entry. No testing section is visible here.
