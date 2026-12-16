# Council RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1, round 4 (issue, arkenoi/qubes-dispvm-fetch), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1/round-4/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised disposable can add files to the output directory in dom0 even when the SHA-256 check passes. The disposable controls the tar stream that dom0 unpacks." WITH "A compromised disposable controls the tar stream dom0 unpacks and can add files to dom0's output directory even when the SHA-256 check passes."
- REPLACE "says the tool brings the file into dom0" WITH "says the tool imports the file into dom0"
- REPLACE "The extra files stay in the new output directory under `~/QubesIncoming/dispvm-fetch/` with mode 0644, and the tool doesn't execute them, so the priority is low." WITH "Priority is low: extra files stay in the new output directory under `~/QubesIncoming/dispvm-fetch/` with mode 0644, and the tool doesn't run them."
- REPLACE "Until fixed, check that the requested file is alone in the output directory before using it." WITH "Until fixed, check the output directory for other files before using the requested file."
- REPLACE "Test setup and all commands:" WITH "Setup and all commands:"

### Reader

1. A compromised disposable can send extra files to dom0 alongside the file the user requested. The SHA-256 check can pass even though the import violates the README's promise that nothing else gets written.

2. Users fetching a single file with `--file` can receive unrequested files in dom0, even with `--sha256`. The extra files stay in the new output directory with mode 0644. The tool doesn't execute them.

3. Not stated. The issue points to PR #2 without describing the fix.

4. Not stated.

5. I'd check whether the fix rejects unexpected archive entries before writing them, whether a rejected import leaves files behind, and whether legitimate single-file and directory imports still work.

6. “Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There's no “Testing and verification” section. I'd open “Decisive lines” to see the successful hash check, exit status and extra file in the same run.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The `--sha256` option lets a disposable send extra files into dom0. The title flags this as a low-priority security issue.

2. Users who fetch files into dom0 with `--sha256` can receive additional files they didn't request.

3. Not stated.

4. Not stated.

5. Can a compromised disposable supply arbitrary extra files while the requested file passes its hash check? Where do those files land, and can they overwrite existing files?

6. None. I read the whole title.

7. Yes. I'd want to see whether the extra files actually reach dom0 despite a successful hash check. No testing section is visible here.
