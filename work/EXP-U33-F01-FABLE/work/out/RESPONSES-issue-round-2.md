# Responses to council round 2 (issue), EXP-U33-F01-issue

Round 2 reviewed `inputs/issue-r2.md`, written by Claude Fable 5.2 and revised by Claude Opus 5.5. Critics: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (5) and Gemini 4 Carbon (1), with the pool narrowed to other families because a Claude model wrote the text. Claude Opus 5.5 wrote these answers and the round-3 artifact `issue-r3.md` (sha256 `d82e394c126779776d416e2e7b9710054c48dee08a04579b838003de8db0f11e`, title in `issue-r3-title.txt`). An earlier Opus 5.5 draft that no round reviewed is kept as `issue-r3-unreviewed-draft.*` and is superseded.

Mechanical check on `issue-r3.md`: `style-check --kind issue --repo QubesOS/qubes-issues --title "Windows qube can leak memory to its block device provider [sec:mid]"`: 0 failures, 1 warning (S6 on the `Models used:` line, which the disclosure rule keeps on one line). 766 visible words by the checker's count, folds included; the visible prose outside the fold is about 600 words, most of it the nine steps that the critics asked to make exact.

## GPT 6.3 Astra

Blocking

1. No warning to use throwaway qubes. Fixed: the steps open with "Use two throwaway qubes, because the test replaces the disk image and sends parts of the Windows qube's memory to the other qube."
2. Expected said "and nothing else", which the scan of chosen ranges can't show. Fixed: "The write in step 8 either puts its 4096 bytes at offset 1 MiB or fails, and the range at 8 MiB stays zero." That is what step 9 reads and what the scan checks; both outcomes occur on the proof page (build 9.1.0.301 lands the write, 9.1.0.302 fails it).

Non-blocking

- Title. Fixed: "Windows qube can leak memory to its block device provider [sec:mid]".
- "a block device from it" and "This needs Qubes Windows Tools". Fixed: sentence 1 names the compromised qube as the one that provides the block device, and the scope sentence starts with "The leak affects only Windows qubes with Qubes Windows Tools that use a block device from another qube". The `sys-usb` example stays.
- "20,495 bytes" without "non-zero". Fixed: "20,495 non-zero bytes that the test hadn't written".
- Mixed mood in the steps and the claim that the script runs exactly those steps. Fixed: every step is an imperative that starts with the qube where it runs. The pointer now says the script "runs steps 2 to 9 against an existing Windows qube", and the fold note says what it does beyond them (two read-test regions, three more writes).
- "one of them" with a byte as antecedent. Fixed: "In this run one of the seven extra pages matched the marked buffer."
- Repeated counts and the hexadecimal line. Fixed: the count is in the summary and in the scan output only; the paragraph after the code block explains the fields and adds only the marked page and the run-to-run variance. The hexadecimal sample is not in the visible text.
- The conjecture about reads writing into pages. Fixed: cut. The ticket says "no run showed a change to Windows memory through reads"; the source analysis stays on the proof page.
- "Upstream master has the same code". Fixed: "I checked the affected functions at upstream commit `df4cd2c55715` but didn't run that version."
- Too many visible elements under Additional information. Fixed: the workaround comes first, the cause is two sentences with one permalink, and the reference build is one clause ("a test build of that fix shape stopped the leak in the same test"). Its details stay on the proof page.
- The fold title. Fixed: "Shipped driver: run log up to the end of the write phase, without two driver version lines". Fold A is log lines 1 to 13 and fold B lines 16 to 145, the last line of the write phase (line 146 starts `PHASE read`).
- The model line. Kept as one line, as the rule requires. It now matches the proof page's steps ("test programs and test setup by Claude Opus 5.5" was missing). Claude Opus 5.5 is credited for its completed review of the plan (council round 1 of EXP-U33-F01, which covered the ticket's plan), not for the empty issue reviews.
- Headings, package version, template and `[sec:mid]`. Kept.
- Placeholders. The judge replaces `PROOF_URL` with the commit permalink of the published proof folder and `UPSTREAM_ARCHIVE_URL` with the archive link of the sent mail, checks both, and files the ticket only after the mail is archived. One upstream report and one Qubes ticket, nothing else.

## Gemini 4 Neon

Blocking

1. Steps 2 and 3 passed `/dev/loopN` to `qvm-block attach`. Fixed: step 2 says `losetup -f --show` "prints a path such as `/dev/loop0`", and step 3 uses `storage:loop0` "using the name without `/dev/`". The log records `BACKEND_LOOP=loop0`.
2. Step 6 lacked `sudo`. Fixed: `sudo xl domid win11` and `sudo xenstore-list /local/domain/$(sudo xl domid storage)/backend/vbd/<that ID>`, in the imperative.
3. The fold dropped the two `DRIVER` lines and stopped 12 lines early. Fixed in part. The fold now runs to line 145, the real end of the write phase, and its note explains the dom0 line about the missing package ("the tools were installed in `win11` from the package's ISO"). Lines 14 and 15 stay out of the fold, with their full content in the note (both files, version <version> and both sha256 values). Rejected: restoring them verbatim. `style-check` fails both lines as "public IP address '<public-ip>'" (checked in this session), and nothing goes out with a failure. Changing the shared checker is outside this item; I list the false positive as a follow-up for the tool's owners in SUMMARY.md. The complete log is linked.
4. Expected didn't match step 9. Fixed: Expected now covers only the step 8 write and the ranges step 9 reads (see GPT point 2). It allows both safe outcomes and makes no claim about the whole image.
5. "non-zero" missing from the count. Fixed.

Non-blocking

- "from it" in sentence 1. Fixed: "a block device the compromised qube provides".
- "This needs ..." and "that qube". Fixed: "The leak affects only ..." and "reached the qube that provides the disk".
- Repetition and stiff phrasing ("such other bytes", "such pages", "by the code"). Fixed: the restated count is gone and so are those phrases.
- Step 4. Fixed: "In `win11`, optionally start a process that keeps writing a marked buffer to C:, so that you can recognize its pages later."
- Privilege, timing and flush. Fixed: step 5 says "as an administrator", step 8 "a few seconds after step 7", step 9 "run `sync`".
- The heavy subject and overstatement in the script pointer. Fixed: "The proof folder has the programs for steps 4, 5, 8 and 9, a script that runs steps 2 to 9 against an existing Windows qube, and the complete logs: PROOF_URL". Step 1 (install Windows and the tools) stays manual.
- Cause pointer, precision and the reference build. Fixed: one permalink to the re-read in `FrontendBackend()` at `df4cd2c55715` (frontend.c line 1863, xenbits gitweb), "takes page addresses from behind the end of the scatter-gather list", and the reference build's outcome ("stopped the leak in the same test").
- Fold note. Fixed: "Here and in the published log, each sample of unrelated guest memory in the scan output is replaced by a marker." and "The script also fills two regions of the image for the read test and runs three more writes than the steps above."

Choice: Neon's choice (a `[sec:mid]` tracking ticket after the upstream report, no downstream PR, the dom0 lookup with `sudo`, the fold scoped to the write phase) is the ticket's design. Kept, except for the checker change, see blocking point 3.

## Gemini 4 Carbon

Blocking

1. The `losetup` and `qvm-block attach` mismatch. Fixed, see Neon's blocking point 1.

Non-blocking

- Channel, template, title, grounds, trailer and placeholders. Kept; the judge replaces both placeholders and runs the check again before `createIssue`.
- The fold note and the QWT install. Fixed: the note gives the sha256 of `xenvbd.sys` and `xenbus.sys`, says that the tools came from the package's ISO, and says that the marker replacement applies in the fold too.
- Steps against Expected and the script. Fixed: (a) step 5 says "as an administrator"; (b) Expected and Actual are about the step 8 write only. The 512-byte write at 51200 is the baseline from before the change, and its scan line (`REGION BASELINE-unshifted ... off=0xc800 ... trigger_bytes=512 other_nonzero=0`) is in the fold, so I didn't add it to step 9; (c) the fold note says what the script does beyond the steps.
- What maintainers would cut. Fixed in part: the count recap after the code block is gone, and the two proof pointers are now one. The summary keeps the measured result (4 KiB to 32 KiB, 20,495 non-zero bytes) because D4.1 wants what was shown in the first lines, and GPT's review wanted that sentence kept.
- Cause permalink, the page-selection limit and the Devices widget. Fixed: one permalink; "The compromised qube has no direct way to choose which pages it gets", as in the upstream report; the scope sentence names `qvm-block` and the Devices widget.
- D0 items. Fixed: (1) the summary names the providing qube; (2) `sys-usb` is in backticks, and "the range at offset 1 MiB stays zero" replaces "the 4 KiB ... stay zero". "xenvbd" stays unquoted as the project's name for the driver, as in the upstream report; (3) "`SUPPORT.md` in the Xen tree" replaces "Xen's `SUPPORT.md`"; (4) the pointer sentence has a three-word subject; (5) step 4 is active with American spelling, and "Qubes builds the shipped driver from xenvbd commit `db1af4dede92`" replaces the passive; (6) step 6 is in the imperative.
