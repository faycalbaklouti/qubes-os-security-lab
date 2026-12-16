# Council RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 34 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube can send a file to a Windows qube through `qubes.OpenInVM`, if the policy allows it. The sending qube controls the file's name and content." WITH "A compromised qube allowed to call `qubes.OpenInVM` on a Windows qube controls the name and content of the file it sends."
- REPLACE "If it sends a batch file or a program, the Windows qube runs it instead of only opening it for viewing or editing." WITH "The Windows qube runs batch files and programs instead of opening them for viewing or editing."
- REPLACE "I tested this on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11. I sent `payload.bat` from a Fedora qube with `qvm-open-in-vm`, and it ran: it wrote the output of `whoami` to a marker file and started Calculator." WITH "On bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, `payload.bat` sent from a Fedora qube with `qvm-open-in-vm` ran. It wrote the `whoami` output to a marker file and started Calculator."
- REPLACE "The policy allows `@dispvm` without a prompt, which reaches a Windows qube only when the caller's default disposable template is a Windows qube." WITH "It allows `@dispvm` without a prompt. This reaches Windows only if the caller's default disposable template is a Windows qube."
- REPLACE "`vm-file-editor.exe` saves the file under the name the caller gave it. It then opens the file with `ShellExecuteEx("open")`, and that call runs program and script types:" WITH "`vm-file-editor.exe` saves the file under the supplied name and opens it with `ShellExecuteEx("open")`, which runs programs and scripts:"
- REPLACE "On Linux qubes, `vm-file-editor` saves the received file without the execute bit before it calls `xdg-open`. Linux qubes on Xfce templates are still affected through `*.desktop` files, which is QubesOS/qubes-core-agent-linux#715." WITH "In Linux qubes, `vm-file-editor` saves the file without the execute bit before calling `xdg-open`. On Xfce templates, `*.desktop` files still run (QubesOS/qubes-core-agent-linux#715)."
- REPLACE "The same service has a second, smaller bug. It writes the received file next to the new temporary directory instead of inside it, and the directory stays empty. A text file sent the same way ends up as `%TEMP%\<guid>notes.txt`, next to an empty `%TEMP%\<guid>` directory." WITH "The same service has a smaller bug: it writes files beside the new temporary directory, leaving it empty. For example, `notes.txt` lands at `%TEMP%\<guid>notes.txt` beside `%TEMP%\<guid>`."
- REPLACE "The qube names are replaced with their roles, and the marker file name is shortened to the one in the steps." WITH "Roles replace qube names. The excerpt and steps omit `l7-` from the marker file name."

### Reader

1. A compromised qube can use `qubes.OpenInVM` to run code in a Windows qube that has Qubes Windows Tools installed. The Windows file handler executes programs and scripts when asked to open them, and the permission prompt doesn't show the filename.

2. Users who approve an OpenInVM request to a Windows qube can unknowingly allow code to run there. Users whose default disposable template is a Windows qube can be affected without a prompt. The report demonstrates this with a batch file on Windows 11.

3. Not stated. The expected behavior is to reject executable files and scripts and keep accepted files inside their temporary directory. The issue links to a separate PR for the fix.

4. Not stated.

5. I'd check how the fix decides which files are safe to open, whether ordinary documents still open and save correctly, and whether the temporary directory bug warrants a separate issue. I'd also ask whether the promptless Windows disposable case was tested or inferred from policy.

6. I would have skimmed these sentences:

   > In Linux qubes, `vm-file-editor` saves the file without the execute bit before calling `xdg-open`.

   > On Xfce templates, `*.desktop` files still run (QubesOS/qubes-core-agent-linux#715).

   > The same service has a smaller bug: it writes files beside the new temporary directory, leaving it empty.

   > For example, `notes.txt` lands at `%TEMP%\<guid>notes.txt` beside `%TEMP%\<guid>`.

   > `main` (`02d51a1`) and the `release4.3` tag `v4.2.2` have the same `vm-file-editor.c`.

   > Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section in the rendered issue. I'd open “Stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube” to confirm which account ran the batch file, then follow the proof link to check the result with the fix applied.
