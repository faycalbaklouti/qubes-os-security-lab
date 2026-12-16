# Council RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-body, round 1 (prose, arkenoi/qubes-dispvm-fetch), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 50 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 46 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 124 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-body/round-1/cut-body-draft.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised disposable, the one qubes-dispvm-fetch starts to fetch the URL, controls the tar stream it sends back to dom0." WITH "A compromised disposable fetching the URL controls the tar stream it sends back to dom0."
- REPLACE "`receive()` doesn't compare entry names with the requested file, and with `--sha256` dom0 hashes only that file, so other files pass along with it." WITH "`receive()` doesn't check entry names against the requested filename. With `--sha256`, dom0 hashes only the requested file."
- REPLACE "The first commit passes the requested name to `receive()` in `--file` mode and rejects the whole transfer if an entry has another name." WITH "In `--file` mode, `receive()` now rejects the whole transfer if any entry name differs from the requested filename."
- REPLACE "Entries accepted before the offending one are only in the staging directory, which the tool already deletes on rejection, so nothing reaches the output directory." WITH "On rejection, the tool deletes the staging directory, so even earlier entries never reach the output directory."
- DELETE "The check sits next to the entry limit, with the other rules on untrusted entries."
- REPLACE "It compares the name rather than counting files, so a single file sent under another name is refused too." WITH "Checking the name also catches a single renamed file, which counting files would miss."
- DELETE "Git clones and auto-detected downloads are unchanged."
- DELETE "The second commit adds three `--file` cases to the suite, and the README gets a line for the rule."
- REPLACE "The extra files stay inside the new output directory with mode 0644, and the tool never runs them, which is why I tagged this low." WITH "I tagged this low because the extra files stay in the new output directory with mode 0644 and the tool never runs them."

### Reader

1. A compromised disposable can send extra files to dom0 alongside a requested download, even when the checksum passes. The fix rejects the entire transfer if any filename differs from the one requested.

2. Users downloading with `--file` can find unrequested files in their output directory. `--sha256` verifies only the requested file. The extra files stay in that directory and the tool never executes them.

3. `receive()` checks every entry name against the requested filename and deletes the staging directory on rejection, including any files already received.

4. Counting files would miss a single file with the wrong name. Checking each name catches that case too.

5. I'd check how duplicate entries with the requested name are handled, whether rejection leaves the output directory clean, and whether ordinary downloads still work with and without `--sha256`.

6. I would have skimmed the disclosure: “Written with AI assistance: AI models found the bug, wrote the patch, the tests and this text, and ran the tests on Qubes OS 4.3.2, without a manual re-run.”

7. Yes. I'd want to see the before and after results, particularly whether a rejected transfer leaves any earlier entries on disk and whether a valid download still succeeds.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a one-line PR title proposing to tighten `--file` mode in `qubes-dispvm-fetch` so dom0 accepts only the single requested file from the disposable's tar stream, marked with a `[sec:low]` tag. Based on the current code, `receive()` accepts arbitrary files and directories regardless of mode, so this looks aimed at closing that gap for single-file downloads. Because the file contains only the title line and no body, the exact behavior, threat scenario, and scope are left unstated.

2. Not stated. The text is only a single title line; it implies `--file` mode currently accepts more than the requested file and tags the issue `[sec:low]`, without saying what fails, how a hostile disposable exploits it, or which users and flags (such as `--sha256`) are affected.

3. Only the high-level goal is stated: accepting only the requested file in `--file` mode. Everything else about what the change actually does is not stated, including whether extra files, directories, symlinks, hardlinks, or `.git` entries are rejected versus skipped, how the archive root `.` entry is handled, whether it enforces an exact match against the sanitized `name`, or whether `--sha256` and `auto` mode are affected.

4. Not stated.

5. Before merging, I would ask for a PR description explaining the concrete threat scenario and why it is rated `[sec:low]`, then check the diff for several details in `qubes-dispvm-fetch`:
- Whether the restriction keys off `mode == "file"` rather than only the `--file` CLI flag, since `--sha256` also sets `mode = "file"` and is the main case where extra files alongside the hashed file would break user expectations.
- Whether `receive()` still permits the archive root `.` directory emitted by `tar -C out -cf - .` while rejecting any subdirectory, non-matching filename, duplicate entry, or extra file, and guarantees exactly one regular file matching `name` is written.
- Whether symlinks, hardlinks, and `.git` entries are rejected outright in file mode instead of taking the existing skip path in `receive()`.
- Whether `auto` mode (which can fall back to `curl` inside the disposable without dom0 knowing ahead of time) stays unaffected, and whether `looks_like_html()` and `--sha256` verification still work cleanly.
- Whether `tests/run-tests.sh` adds hostile-disposable cases for `--file` and `--sha256` (extra files, wrong filename, a directory named `name`, a symlink alongside the file) plus a normal single-file regression test.

6. None. The file contains only one ten-word title line, so I read all of it without skimming or skipping anything.

7. There is no "Testing and verification" section in the provided text, collapsed or otherwise, because the file contains only the title line. If the PR body included one, I would open it to see whether hostile tar-stream cases for `--file` and `--sha256` and a normal download were tested, and whether the run used only the local stand-in harness or a real Qubes dom0.
