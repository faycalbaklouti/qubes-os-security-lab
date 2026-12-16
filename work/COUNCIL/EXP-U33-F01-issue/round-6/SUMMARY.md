# Council EXP-U33-F01-issue, round 6 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-r6.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 51 s |
| reader issue-r6.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-r6.md

Cut text: `/srv/lanes/council/EXP-U33-F01-issue/round-6/cut-issue-r6.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube can receive unrelated data from the memory of a Windows qube that uses one of its block devices." WITH "A compromised qube can receive unrelated memory from a Windows qube using one of its block devices."
- REPLACE "I tested this on Windows 11: one 4 KiB write reached the qube that provides the disk with seven extra pages of Windows memory, one of them from another process." WITH "In my Windows 11 test, the disk provider received seven extra pages of Windows memory with one 4 KiB write. One page came from another process."
- REPLACE "In my run with the shipped driver, the scan of the image printed:" WITH "Image scan from my run with the shipped driver:"
- REPLACE "The contents of the extra pages varied between runs." WITH "The extra pages' contents varied by run."
- REPLACE "I reported the bug upstream at UPSTREAM_ARCHIVE_URL as a normal bug, because `SUPPORT.md` in the Xen tree says that the Windows frontend trusts its backend." WITH "I filed a normal bug at UPSTREAM_ARCHIVE_URL because Xen's `SUPPORT.md` says the Windows frontend trusts its backend."
- REPLACE "The bracketed line in the excerpt stands for two left-out lines. They report" WITH "The bracketed note replaces two lines reporting"
- REPLACE "Line 7 comes from dom0, which doesn't have the Qubes Windows Tools package: `win11` got the tools from the ISO in that package." WITH "Line 7 refers to dom0, where Qubes Windows Tools isn't installed. `win11` got the tools from the package's ISO."
- REPLACE "Here and in the published log, a marker replaces each sample of unrelated guest memory in the scan output." WITH "Both logs replace each sample of unrelated guest memory with a marker."

### Reader

1. A Windows qube can leak memory to a less trusted qube that provides one of its disks. The report shows that the disk provider received data from another Windows process during a write.

2. Windows qubes running xenvbd and using block devices from another qube are affected. Writes can succeed at the wrong disk offset and expose unrelated memory. Reads can also return data from the wrong offset.

3. The issue mentions a three-part fix and reports that a test build stopped the leak. What all three parts do is not stated.

4. Not stated. I couldn't tell whether the weaker version described in the last sentence was the version tested or part of a different proposal.

5. Which version of the fix passed the test? Does it also correct misplaced reads and writes? I'd want to see normal disk I/O and reconnection tests before merging.

6. I would have skimmed these sentences:
   - “The extra pages' contents varied by run.”
   - “The report describes a three-part fix.”
   - “Written with AI assistance: AI models found and verified the bug, ran the tests and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I wouldn't open the shipped-driver log on the first pass because the visible scan already shows the leak. I'd open a section showing the fixed driver's results.
