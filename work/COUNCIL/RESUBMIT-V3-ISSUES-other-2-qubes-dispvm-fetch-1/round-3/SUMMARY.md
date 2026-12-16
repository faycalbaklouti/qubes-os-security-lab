# Council RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1, round 3 (prose, arkenoi/qubes-dispvm-fetch), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 24 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. `qubes-dispvm-fetch` lets a disposable send additional files into dom0 when the user requests SHA-256 verification. The title flags this as a low-priority security issue.

2. Users fetching a file into dom0 with `--sha256` can receive files they didn't request.

3. Not stated.

4. Not stated.

5. Can a compromised disposable choose the extra filenames and contents? Does the fix reject unexpected files before writing them to dom0, while still accepting the requested file when its checksum matches?

6. None.

7. Yes. I'd want to see which files reached dom0 before and after the fix, and whether a normal verified download still works. No testing section is visible in the supplied title.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes OS 4.3.2, a `--sha256` download with the tool at `1cb87db` printed `SHA-256 verified in dom0`, exited 0 and saved `planted-extra.txt` next to the verified `artifact.txt`." WITH "On Qubes OS 4.3.2, `--sha256` saved an extra file alongside the verified file and exited 0."
- REPLACE "Until this is fixed, check that the output directory holds only the requested file before using it." WITH "Until fixed, check that the requested file is alone in the output directory before using it."
- REPLACE "The test setup and every command are on the proof page:" WITH "Test setup and all commands:"

### Reader

1. A compromised disposable can send extra files into dom0 alongside a requested download. The tool verifies the requested file’s hash and reports success even though it also saved the extra files.

2. Users fetching a single file with `--file` can receive additional files they never requested, even with `--sha256`. The files stay in the new output directory with mode 0644. The tool doesn’t execute them.

3. Not stated. The report points to PR #2 but doesn’t describe its fix.

4. Not stated.

5. I’d check whether PR #2 rejects unexpected files regardless of their order in the archive, leaves no extra files behind on failure, and preserves legitimate multi-file downloads.

6. “Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.”

7. There’s no “Testing and verification” section here. I’d open “Decisive lines” to see the successful hash check, exit status and directory listing from the same run.
