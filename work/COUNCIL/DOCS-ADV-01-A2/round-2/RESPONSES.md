# DOCS-ADV-01-A2, round 2: responses

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. 25 cuts: 16 applied as written, 2 applied with a mechanical change, 5 rejected, 2 applied and then reverted. The reader's questions led to two moved notes (04-HIGH, 08-MEDIUM), which are the only author wording of this round. No cut touched a verbatim block.

`git diff --shortstat` against `main` `7a81f735`: before the round 14 files, +2923 -883; after it 14 files, +2921 -883.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | 00a: "In a live test on Qubes OS 4.3.2, `sys-usb` ..." | applied |
| 2 | 00a: "The version alone doesn't establish safety." | rejected: it turns a direct sentence about what the check shows into an abstract noun ("safety", W2); the original "The check tells you the version, not whether you are safe." is already short |
| 3 | 01-HIGH, 06-MEDIUM: "still only in security-testing and current-testing" | applied on both pages |
| 4 | 02-HIGH: "In a live test on Qubes OS 4.3.2, the stock GUI daemon ..." | applied |
| 5 | 02-HIGH: delete ", the version that fixes the bug described in QSB-128," | applied, with the comma that the deletion left before "and" removed |
| 6 | 02-HIGH: "Until you install the update, disable override-redirect windows in dom0 for individual high-risk untrusted qubes." | applied |
| 7 | 02-HIGH, 05-MEDIUM: "The patch is available for `main` and `release4.3`:" | applied on both; it keeps the singular that round 1 asked for |
| 8 | 04-HIGH, 07-MEDIUM: "The standalone patch is available for ..." | applied on both |
| 9 | 04-HIGH: "In a live test on Qubes OS 4.3.2, a named disposable ..." | applied |
| 10 | 05-HIGH: "You must have attached the microphone ..." | rejected: the sentence states the precondition of the security grounds (qubes-description-quality D4.1), and "The precondition is" names it as such; "You must have attached" can read as an instruction to the user |
| 11 | 05-HIGH: "Test modes: `slow_reader` and `throttle`." | applied |
| 12 | 05-HIGH: "Test modes: `zero_read_wedge` and `stall_reattach`." | applied |
| 13 | 05-HIGH: "Four scenarios:" | applied; a lead-in still separates the two tables, as round 1 asked |
| 14 | 05-MEDIUM: "A live test on Qubes OS 4.3.2 restarted `qubesd` while a 20-second rule was active." | applied; the next sentence states what was shown (2 of 2 ping replies after the rule expired) |
| 15 | 05-MEDIUM: "Temporary rules use `expire=`, such as ..." | rejected: "such as" then has no noun to give an example of; in the original the command is an example of a rule |
| 16 | 06-MEDIUM: "By default a qube boots a kernel from the VM kernel packages installed in dom0." | applied |
| 17 | 06-MEDIUM: "No module parameter disables the XDP headroom loop. It needs a kernel patch." | applied |
| 18 | 07-MEDIUM: "The qube must have opened the connection ..." | rejected, as 10: the precondition of the security grounds |
| 19 | 08-MEDIUM: "The qube must be allowed popup windows, as it is by default." | rejected, as 10; "must be allowed popup windows" also reads poorly |
| 20 | 08-MEDIUM: "The Qubes Security Team published the official bulletin, [QSB-132][qsb132], on 17 December 2026." | applied |
| 21 | VPN 01: "In a live capture, a test qube kept sending ..." | applied |
| 22 | VPN 02: one sentence for the two templates | applied, then reverted: the joined sentence has three code identifiers, and style-check warns on it (W11, at most two per sentence); the reviewed split stays |
| 23 | VPN 02: "The network-namespace model showed two more behaviors of `50-vpn-fail-closed`:" | applied |
| 24 | VPN 03: one sentence for the route | applied, then reverted, for the same reason (W11) |
| 25 | folder-03 README: the audio qube audit in one sentence | the tool found no match because the critic escaped the quotes around "Audio qube"; applied by hand with the real quotes, otherwise as written |

## Reader questions

1. 04-HIGH, the comments of the command block: the block is the workaround example from `main`, kept byte for byte like every command and trace block of these pages. The sentences that correct its two comments came after the block. They now come before it, opened by "Two comments in the block below promise more than its commands do.", so a reader who copies the commands reads the correction first.
2. 08-MEDIUM, the comments of the blocks: the note on the "What to do" block already came before it ("The comments in the block below are older than that test."). The note on the "Am I affected?" block moved before that block too, and it now starts with the answer: "If `rpm -q qubes-gui-daemon` prints 4.3.21 or later and you restarted the user session after the update, the fix of QSB-132 is in effect." The date of the comment follows.
3. Stable, testing or project patch only: checked against the r4.3 index of 18 December 07:23 UTC (round 1, question 2). Stable: `qubes-gui-daemon` 4.3.20 (02-HIGH). Testing only: 4.3.21 (08-MEDIUM), the QSB-129 kernels and the newer kernels (01-HIGH, 06-MEDIUM). Project patches only: 00a, 04-HIGH, 05-HIGH, 05-MEDIUM, 07-MEDIUM and VPN 03. The ranked table of the folder-01 README and the "What to do" of each page agree.
4. Links to evidence and workarounds: `render_md.py --check` resolves every relative link and anchor in this repository. That includes the WORKAROUNDS.md sections that the pages send readers to (4, 8 with its steps 2 and 3, 18.2, 18.4, 21A, 21B and 24). It gives 0 errors and 0 warnings on all 14 pages.
5. The code-execution sections of the VPN pages: kept. Every advisory of the tracker has this section, folder 02 included, and the proof notes and Trace 46 are linked only from there. It is the last section of each page, after the answer readers came for, with its detail folded.

## Sentences the reader skimmed (answer 6)

All kept. "The proof index has the matrix of unusual mechanisms `M1` to `M12`." and "Trace 46 is the recorded run." carry the links to the proof index and to Trace 46, and the task keeps every link target. "The class covers memory-safe Python 3, ..." defines Class A2, which the sentence before it names. "The analysis found that they don't execute attacker code or control the instruction pointer." is the result of the section. "Both `git apply --check` and `git am` passed." is the recorded result of the withdrawn combined patch. The model lines are the required disclosure.

Author wording added in this round: only the two moved notes above. Round 3 reviews them.
