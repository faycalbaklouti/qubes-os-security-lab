# FACTS: QubesOS/qubes-issues#11364 (issue body rewrite, kind sec:mid, template Bug report)

- Title (unchanged, for context only): qubes.OpenInVM runs batch files in Windows qubes with Qubes Windows Tools [sec:mid]
- HARD CONSTRAINT: a commenter quoted the Expected behavior. The "### Expected behavior" section must be exactly this one sentence, word for word, and nothing else: Executable and script types are refused rather than executed, and accepted files are placed inside their temporary directory.
- What the user sees: a sending qube can make a Windows qube run a batch file or program instead of opening a document.
- Security grounds, attacker: a compromised qube that the policy lets call `qubes.OpenInVM` on a Windows qube; it controls the file name and contents.
- Security grounds, boundary: the file's commands run in the receiving Windows qube, which should only open it for viewing or editing.
- Security grounds, precondition: a Windows qube with the optional Qubes Windows Tools; the default `qubes.OpenInVM` prompt asks for approval without showing the file name. The policy allows `@dispvm` without prompting. This reaches Windows only if the caller's default disposable template is a Windows qube.
- Security grounds, shown: on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, `payload.bat` sent from a Fedora qube with `qvm-open-in-vm` ran: it wrote a marker file with the output of `whoami` and started Calculator.
- On Linux qubes, `vm-file-editor` saves the received file without the execute bit before it calls `xdg-open`.
- Related: on Xfce templates `xdg-open` runs `*.desktop` files, so Linux qubes are affected through desktop entries; that is QubesOS/qubes-core-agent-linux#715.
- A second, smaller bug in the same service: the service writes the file as `%TEMP%\<guid><filename>` beside the new temporary directory, leaving it empty.
- Steps (1): Install Qubes Windows Tools 4.3.0 in a Windows qube `win`.
- Steps (2): In a qube `work`, create `payload.bat` with the two lines `whoami > C:\Users\Public\payload-ran.txt` and `start calc.exe`.
- Steps (3): In `work` run `qvm-open-in-vm win payload.bat` and approve the prompt.
- Expected: exactly the quoted sentence above.
- Actual (observation): the batch file runs in `win`: Calculator starts and `C:\Users\Public\payload-ran.txt` holds the `whoami` output. A text file sent the same way is written as `%TEMP%\<guid>notes.txt` next to an empty `%TEMP%\<guid>` directory.
- Cause pointer (one permalink): `vm-file-editor.exe` saves the file under the caller's name and opens it with `ShellExecuteEx("open")`, which runs program and script types: https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c#L239-L266
- Workaround: deny `qubes.OpenInVM` to Windows qubes in the policy, for example `qubes.OpenInVM * @anyvm win deny` in `/etc/qubes/policy.d/30-user.policy`, and copy files with `qvm-copy` instead.
- Affected releases: Qubes OS 4.3 with Qubes Windows Tools 4.3.0-1; `main` (`02d51a1`) and the `release4.3` tag `v4.2.2` have the same `vm-file-editor.c`.
- Our open PR with the fix: QubesOS/qubes-core-agent-windows#21; a maintainer's review there asks to keep opening documents with their system handlers and to block dangerous handlers, so the fix design is discussed in the PR. Don't describe the fix design in the issue.
- Proof page (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md
- Fold (one, the observed stock run; decisive lines, copy exactly; summary line "Stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube"):
```
vm-file-editor.exe sha256: b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca
--- calling qube: qvm-open-in-vm <windows qube> payload.bat
--- Windows qube while the request is open
CalculatorApp  pid=3524   started=14:24:57 title=''
marker l7-payload-ran.txt: host\user
--- calling qube: qvm-open-in-vm <windows qube> notes.txt
--- Windows qube while the request is open
Notepad        pid=5032   started=14:25:49 title='73f794bb-8b87-4efb-a716-6366f82fbf6bnotes - Notepad'
```
- Note for the fold: the qube names were replaced by their roles; the payload used in that run wrote `C:\Users\Public\l7-payload-ran.txt`.
- Below the fold, one line: The proof page has the full log, full-screen screenshots and the run with the PR.
- Last line of the body, exactly: Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
