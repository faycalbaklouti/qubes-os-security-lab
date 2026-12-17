# Responses to council round 1 (issue), EXP-U33-F01-issue

Round 1 reviewed `inputs/issue.final.md`, written by Claude Fable 5.2. It first ran on 14 Dec with one valid critique (GPT 6.3 Astra) during a provider outage; that record is kept in `../round-1-incomplete-20261214/`. This re-run on 15 Dec has three valid critiques: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (4) and Gemini 4 Carbon (3). The Claude Opus 5.5 critic returned an empty answer, which counts as no review.

Claude Opus 5.5 wrote these answers and the round-2 artifact `issue-r2.md` (sha256 `af52753b69ea3ddd8e5cfa51a5bf25e1a616f1bf161856e68fdb4ac0c14062f5`) with the title in `issue-r2-title.txt`. The visible text grew from 485 to 711 words outside the fold (the style check's count, which includes the visible output lines), because the critics asked for the cause sentences, the steps that produce the quoted output, the definitions of the scanner fields, two more output lines and the untested scope of master. The fold grew because all three asked for the verbatim log with its header instead of a shortened excerpt.

Mechanical check on `issue-r2.md` with the title: `style-check --kind issue --repo QubesOS/qubes-issues`: 0 failures, 1 warning (S6 on the one-line `Models used:` sentence, which the rule requires as one line).

## GPT 6.3 Astra

Blocking

1. "One of them is a page of a buffer that another process was writing to its system disk" presents a run result as the outcome of the steps. Fixed. Step 4 now starts the marked-buffer process (optional, only to recognise pages), Actual behavior keeps the present tense for what the steps always produce (zeros at 1 MiB, the 4096 bytes and seven more pages at 8 MiB) and reports the buffer page in the past tense for my run: "In this run the seven extra pages held 20,495 such other bytes, and one of them was a page of that buffer. What the extra pages held varied between runs."
2. The fold wasn't verbatim. Fixed. The fold is now log lines 1-13 and 16-133 of 02-shipped-driver.log, byte for byte (checked with a script against the log), so every command and every `ascii=` line is complete. Lines 14 and 15, the two `DRIVER` lines, are left out, and a sentence between the two blocks says so and what they give. Reason: the mechanical check reads `ver=<public-ip>` as a public IP address, and a text with a FAIL can't be posted. The two lines stay in the linked log, and the release line states the version. The false positive is a follow-up for the checker, not for this text.
3. The model line conflated test roles. Fixed: "test build and test runs by Claude Fable 5.2, test setup by Claude Opus 5.5, status checks by GPT 6.3 Astra". The earlier live runs of Claude Opus 5.5 and Gemini 4 Neon are verification, which the line credits as "verification by Claude Opus 5.5 and Gemini 4 Neon".

Non-blocking

- Title. Fixed differently: "Windows qube can leak memory to the qube its block device comes from [sec:mid]". It names the qube the user meets first, says "can leak" rather than "can read", has no ambiguous "its" (it binds to the subject), no component prefix, and 68 characters before the tag. "storage qube" isn't a Qubes term, so I didn't use it.
- Heavy subject and the "This needs"/"the other qube" referents. Fixed: the first subject is "A compromised qube", the second sentence starts with "The compromised qube", and the text uses "the compromised qube" throughout.
- "so no default setup is affected". Fixed: the sentence now describes the configuration that is needed and drops the claim about defaults.
- "AppVM". Fixed: "app qube".
- Expected and Actual wording. Fixed: "The image holds the 512 bytes at offset 51200 and the 4096 bytes at 1 MiB, and nothing else", and "the 4 KiB at offset 1 MiB stay zero".
- "seven pages of other memory". Fixed: "the seven extra pages held 20,495 bytes that the test hadn't written".
- The categorical limits and the dom0 sentence. Fixed: "The tests didn't show control over which pages leak." The dom0 sentence and the repeated precondition are cut.
- "Upstream master has the same code". Fixed: "Upstream master `df4cd2c55715` has the same code, which I read but didn't run."
- "Qubes takes PV driver updates from upstream". Cut.
- Template, `[sec:mid]`, workaround and links. Kept.
- Mechanical check. Done, see above.

## Gemini 4 Neon

Blocking

1. Wrong reviewer list. Fixed: "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5". Claude Opus 5.5 reviewed the plan (mail item round 1), and its cross-family review is credited under verification. Gemini 4 Carbon reviewed the mail in round 2 and this issue in this round. The models of later rounds are checked against their summaries before the item is queued.
2. Truncated fold without the header. Fixed, see GPT point 2. The fold now starts at the first line of the log, with the host, kernel, Xen and package versions, the Driver Verifier state (`Verifier Flags: 0x00000000`) and the initial `sector-size=512` and `LogicalSectorSize : 512`. The only cut is the two `DRIVER` lines, explained in the fold. The timestamps no longer jump, because each output appears in the order the log has it.
3. Steps, Expected and Actual didn't match, and the device ID was hard-coded. Fixed: the steps give both offsets (51200 and 1 MiB), check both, start the optional marked-buffer process, keep the handle open, use the loop device that `losetup` prints, and look up the domain ID and the device ID instead of hard-coding 51840. Step 8 says "right after step 7". The scanner fields are defined under the output.
4. No cause pointer, and master's untested status. Fixed: Additional information has three sentences on the cause in xenvbd, and master is "read but didn't run".

Non-blocking

- Cuts in Additional information and the label prefixes. Fixed: the three sentences are cut and the labels are gone; the facts are plain sentences.
- The USB example and the silent success. Fixed: "a block device attached from the compromised qube with `qvm-block`, for example a USB drive that sys-usb provides"; Actual behavior starts with "The write in step 8 returns success".
- The overwrite limit without the read path. Fixed: "Reads take the same path, so by the code the compromised qube could also write into such pages, but no run showed that." The timing note is in the steps ("right after step 7").
- Heavy subjects in the summary and the title. Fixed, see GPT.
- Pronouns and repeated nouns. Fixed: "the compromised qube" is the one role noun; "its system disk" is now "C:"; the second workaround sentence is cut.
- "SUPPORT.md of Xen". Fixed: "Xen's `SUPPORT.md`".
- "AppVM". Fixed.
- Parallel steps. Fixed: each step starts with the qube it runs in, apart from the optional step 4 and the setup in step 1. The steps are longer than the human median because a maintainer needs the offsets, the IDs and the order to reproduce the result.
- The skipped `page+0x00000` line. Fixed: the visible excerpt is a contiguous slice of the log (checked), now with the `first_foreign_byte_at` and `ascii` lines that show the marked text of the other process.
- `package qubes-windows-tools is not installed` in the log. Fixed on the proof page: its Environment section says that the tools were installed in the Windows qube from the package's ISO and that the package isn't in this dom0. That dom0 line is in fold block A.

## Gemini 4 Carbon

Blocking

1. Steps and Actual mismatch, and present tense for a one-run result. Fixed as in GPT point 1 and Neon point 3. The template is named in step 1. The IDs are looked up in dom0 rather than in the compromised qube, because that is how the test ran them and D3.5 asks for steps that were run as written; the write itself runs in `storage` as root, which is what the trace shows ("MUTATION FROM INSIDE THE BACKEND QUBE storage", `XS_WRITE_OK`). The device ID is no longer hard-coded.
2. The fold dropped commands and truncated lines. Fixed, see GPT point 2. I chose the verbatim slice over the whole log because the read phase after line 133 adds nothing the issue claims; the whole log is behind PROOF_URL.
3. Claude Opus 5.5 missing from review, GPT 6.3 Astra credited with tests, and the S6 warning. Fixed as in Neon point 1 and GPT point 3. The S6 warning stays on the one-line `Models used:` sentence, which the rule requires as one line.

Non-blocking

- The decisions that match the norms. Kept. Sentence 1 now says "when the Windows qube writes to a block device from it", so the leak is tied to writes from the start, and Additional information says that the tests didn't show control over which pages leak.
- Cuts in Additional information and the duplicate pointer to the scripts. Fixed: the three sentences, the repeated version and the labels are gone. The proof link appears once in the steps; the last sentence says that the same folder has the logs and the reference change.
- Title pronoun. Fixed, see GPT.
- Heavy subject, demonstratives, role nouns and the double "of". Fixed.
- "AppVM", "is empty" and "SUPPORT.md of Xen". Fixed.

## Round 2 critics

Fable 5.2 critic calls are answered by Claude Opus 5.5 at the moment, and Claude Opus 5.5 wrote this revision, so round 2 runs council.py with the critic pool narrowed to GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (`council_nonself.py` in the lane's work folder).
