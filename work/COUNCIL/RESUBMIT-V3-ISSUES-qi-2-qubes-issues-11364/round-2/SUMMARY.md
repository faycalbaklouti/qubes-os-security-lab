# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |
| cut FACTS.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader FACTS.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 37 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It controls the name and content of the file it sends through `qubes.OpenInVM`, and the Windows qube runs batch files and programs instead of opening them for viewing or editing." WITH "The sender controls the file name and content. The Windows qube runs the file received through `qubes.OpenInVM` instead of opening it for viewing or editing."
- REPLACE "This only affects Windows qubes with the optional Qubes Windows Tools." WITH "This requires the optional Qubes Windows Tools."
- REPLACE "The default policy asks the user first, and the `qubes.OpenInVM` prompt doesn't show the file name. It allows `@dispvm` without a prompt." WITH "The default policy prompts without showing the file name, but allows `@dispvm` without a prompt."
- REPLACE "The same service has a smaller bug: it writes files beside the new temporary directory, leaving it empty. For example, `notes.txt` lands at `%TEMP%\<guid>notes.txt` beside `%TEMP%\<guid>`." WITH "The same service also writes files beside the new temporary directory, leaving it empty. `notes.txt` lands at `%TEMP%\<guid>notes.txt`."
- REPLACE "As a workaround, deny `qubes.OpenInVM` to Windows qubes in `/etc/qubes/policy.d/30-user.policy`, for example with `qubes.OpenInVM * @anyvm win deny`, and copy files with `qvm-copy` instead." WITH "To deny `qubes.OpenInVM` to Windows qubes, add a rule such as `qubes.OpenInVM * @anyvm win deny` to `/etc/qubes/policy.d/30-user.policy`. Copy files with `qvm-copy` instead."
- REPLACE "The review there is still settling how documents keep opening in their usual applications." WITH "How to keep opening documents in their usual applications is still under review."
- REPLACE "The qube names are replaced with their roles, and the marker file name is shortened to the one in the steps." WITH "Qube roles replace names, and the marker filename is shortened to match the steps."

### Reader

1. A compromised qube can send a file to a Windows qube for viewing and have Windows execute it instead. The report also describes a separate bug where the receiving service saves files outside their intended temporary directory.

2. Users of Qubes Windows Tools who approve an OpenInVM request can unknowingly run commands from the sending qube. The approval prompt doesn't show the filename. No prompt is needed if the sender uses `@dispvm` and its default disposable template is a Windows qube.

3. QubesOS/qubes-core-agent-windows#21 corrects the temporary file path and prevents received programs and scripts from running. How to preserve the usual application associations for documents remains under review.

4. Windows uses the `open` action to execute programs and scripts as well as open documents. The rationale for the particular fix in #21 is not stated.

5. I'd check which file types the fix accepts, whether ordinary documents still open in their usual applications, and whether every accepted file stays inside its temporary directory. I'd also ask whether the promptless Windows disposable case was tested.

6. I would have skimmed these sentences:

   - “The same `vm-file-editor.c` is on `main` and in `v4.2.2`.”
   - “On Linux qubes with Xfce templates, `*.desktop` files sent this way run too (QubesOS/qubes-core-agent-linux#715).”
   - “Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open the stock Windows 11 results to confirm the observed execution, then follow the proof link for the patched run and ordinary document tests.

## FACTS.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364/round-2/cut-FACTS.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "a qube that sends a file to a Windows qube to open can send a batch file or a program instead, and Windows runs it." WITH "a sending qube can make a Windows qube run a batch file or program instead of opening a document."
- REPLACE "it controls the file name and the content of the file it sends." WITH "it controls the file name and contents."
- REPLACE "the file's commands run in another qube, the Windows qube, which should only open the file for viewing or editing." WITH "the file's commands run in the receiving Windows qube, which should only open it for viewing or editing."
- REPLACE "the default policy asks the user first and the `qubes.OpenInVM` prompt doesn't show the file name, and it allows `@dispvm` without a prompt, which reaches a Windows qube only when the caller's default disposable template is one." WITH "the default `qubes.OpenInVM` prompt asks for approval without showing the file name. The policy allows `@dispvm` without prompting. This reaches Windows only if the caller's default disposable template is a Windows qube."
- REPLACE "the received file is written next to the new temporary directory, as `%TEMP%\<guid><filename>`, instead of inside it, and the directory stays empty." WITH "the service writes the file as `%TEMP%\<guid><filename>` beside the new temporary directory, leaving it empty."
- REPLACE "the full log, the full-screen screenshots and the run with the PR are on the proof page." WITH "The proof page has the full log, full-screen screenshots and the run with the PR."

### Reader

1. A compromised qube can use `qubes.OpenInVM` to run commands in a Windows qube with Qubes Windows Tools. The receiving service also saves files beside the temporary directory it creates instead of inside it.

2. Users who approve an OpenInVM request to a Windows qube can unknowingly run a program or script because the prompt doesn't show the filename. The default policy also permits this without a prompt if the caller's default disposable template is Windows. The report demonstrates execution on Windows 11 with Qubes Windows Tools 4.3.0-1.

3. The expected result is to refuse executable and script types and save accepted files inside their temporary directory. How the linked PR implements that is not stated.

4. Not stated. The report explains why the current behavior is unsafe and mentions the maintainer's preference for keeping system document handlers.

5. I'd check whether the fix prevents execution through dangerous file handlers while preserving normal document opening and editing. I'd also check that accepted files land inside the temporary directory and are cleaned up afterward.

6. I would have skimmed these sentences:
   - “On Linux qubes, `vm-file-editor` saves the received file without the execute bit before it calls `xdg-open`.”
   - “Related: on Xfce templates `xdg-open` runs `*.desktop` files, so Linux qubes are affected through desktop entries; that is QubesOS/qubes-core-agent-linux#715.”
   - “Don't describe the fix design in the issue.”
   - “Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in the supplied text. I'd open “Stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube” to check the evidence of execution, then follow the proof link for the results with the fix.
