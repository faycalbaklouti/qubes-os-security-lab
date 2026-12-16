# Council RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1, round 1 (prose, arkenoi/qubes-dispvm-fetch), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE ", because the disposable writes the tar stream that the tool unpacks in dom0." WITH " because it controls the tar stream unpacked in dom0."
- REPLACE "In `--file` mode, `receive()` accepts every regular file in the stream, but it checks the hash of the requested file only:" WITH "In `--file` mode, `receive()` accepts every regular file but checks only the requested file's hash:"
- REPLACE "so I think the priority is low." WITH "so the priority is low."
- REPLACE "Until this is fixed, make sure the output directory holds only the requested file before you use it." WITH "Until fixed, check that the output directory contains only the requested file before using it."
- DELETE "Any code running in the disposable can do that."
- REPLACE "I used a throwaway disposable template that was set up to add `planted-extra.txt`." WITH "My throwaway disposable template added `planted-extra.txt`."
- DELETE "Actual: both files are written, and the tool reports success."
- REPLACE "PR #2 fixes this. In `--file` mode it rejects the transfer when the stream holds anything besides the requested file, so nothing gets written." WITH "PR #2 rejects `--file` transfers containing anything besides the requested file before writing anything."

### Reader

1. A compromised disposable can send extra files into dom0 alongside a download that passes SHA-256 verification. PR #2 rejects such transfers before writing any files.

2. Users fetching a file into dom0 from a compromised disposable can receive additional, unverified files despite a successful hash check. The files stay in the new output directory and aren't executed automatically.

3. PR #2 rejects `--file` transfers containing anything besides the requested file before writing anything to disk.

4. The README promises that the disposable can't write anything else in dom0. Checking the requested file's hash alone doesn't enforce that promise.

5. I'd check that an unexpected entry appearing after the requested file still leaves the output directory empty, that duplicate filenames are rejected, and that ordinary downloads and Git clones still work. I'd also check why the reproducer omits `--file` when the description identifies that mode specifically.

6. I'd have skimmed these sentences:
   - “My throwaway disposable template added `planted-extra.txt`.”
   - “Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There is no “Testing and verification” section in the rendered text. I'd open “Decisive lines” to check that the rejected transfer left no files behind and that the normal download still succeeded.
