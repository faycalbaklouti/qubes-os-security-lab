### Qubes OS release

4.3.2, with Qubes Windows Tools 4.3.0-1

### Brief summary

A compromised qube can send a file to a Windows qube through `qubes.OpenInVM`, if the policy allows it. The sending qube controls the file's name and content. If it sends a batch file or a program, the Windows qube runs it instead of only opening it for viewing or editing. I tested this on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11. I sent `payload.bat` from a Fedora qube with `qvm-open-in-vm`, and it ran: it wrote the output of `whoami` to a marker file and started Calculator.

This only affects Windows qubes with the optional Qubes Windows Tools. The default policy asks the user first, and the `qubes.OpenInVM` prompt doesn't show the file name. The policy allows `@dispvm` without a prompt, which reaches a Windows qube only when the caller's default disposable template is a Windows qube.

### Steps to reproduce

1. Install Qubes Windows Tools 4.3.0 in a Windows qube `win`.
2. In a qube `work`, create the batch file:
   ```
   cat > payload.bat <<'EOF'
   whoami > C:\Users\Public\payload-ran.txt
   start calc.exe
   EOF
   ```
3. In `work`, run `qvm-open-in-vm win payload.bat` and approve the prompt.

### Expected behavior

Executable and script types are refused rather than executed, and accepted files are placed inside their temporary directory.

### Actual behavior

The batch file runs in `win`: Calculator starts and `C:\Users\Public\payload-ran.txt` holds the `whoami` output.

### Additional information

`vm-file-editor.exe` saves the file under the name the caller gave it. It then opens the file with `ShellExecuteEx("open")`, and that call runs program and script types: https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c#L239-L266

On Linux qubes, `vm-file-editor` saves the received file without the execute bit before it calls `xdg-open`. Linux qubes on Xfce templates are still affected through `*.desktop` files, which is QubesOS/qubes-core-agent-linux#715.

The same service has a second, smaller bug. It writes the received file next to the new temporary directory instead of inside it, and the directory stays empty. A text file sent the same way ends up as `%TEMP%\<guid>notes.txt`, next to an empty `%TEMP%\<guid>` directory.

As a workaround, deny `qubes.OpenInVM` to Windows qubes in `/etc/qubes/policy.d/30-user.policy`, for example with `qubes.OpenInVM * @anyvm win deny`, and copy files with `qvm-copy` instead.

`main` (`02d51a1`) and the `release4.3` tag `v4.2.2` have the same `vm-file-editor.c`. The fix is discussed in QubesOS/qubes-core-agent-windows#21.

<details><summary>Stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube</summary>

I replaced the qube names with their roles. The payload in this run wrote `C:\Users\Public\l7-payload-ran.txt`.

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

</details>

The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md) has the full log, the full-screen screenshots and the run with the PR.

Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
