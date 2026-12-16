### Qubes OS release

R4.3, with Qubes Windows Tools 4.3.0-1. The same `vm-file-editor.c` is on `main` and in `v4.2.2`.

### Brief summary

A compromised qube can run commands in a Windows qube by sending it a batch file or a program to open. It controls the name and content of the file it sends through `qubes.OpenInVM`, and the Windows qube runs batch files and programs instead of opening them for viewing or editing. Reproduced on bare-metal Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11: `payload.bat` sent from a Fedora qube with `qvm-open-in-vm` ran. It wrote the `whoami` output to a marker file and started Calculator.

This only affects Windows qubes with the optional Qubes Windows Tools. The default policy asks the user first, and the prompt doesn't show the file name. It allows `@dispvm` without a prompt. This reaches Windows only if the caller's default disposable template is a Windows qube.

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

`vm-file-editor.exe` saves the file under the supplied name and opens it with `ShellExecuteEx("open")`, which runs programs and scripts: https://github.com/QubesOS/qubes-core-agent-windows/blob/02d51a15f681ffc9207e2c02d823126c672c105d/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c#L239-L266

On Linux qubes with Xfce templates, `*.desktop` files sent this way run too (QubesOS/qubes-core-agent-linux#715).

The same service has a smaller bug: it writes files beside the new temporary directory, leaving it empty. For example, `notes.txt` lands at `%TEMP%\<guid>notes.txt`.

As a workaround, deny `qubes.OpenInVM` to Windows qubes in `/etc/qubes/policy.d/30-user.policy`, for example with `qubes.OpenInVM * @anyvm win deny`, and copy files with `qvm-copy` instead.

QubesOS/qubes-core-agent-windows#21 fixes the temporary path and stops received programs and scripts from running.

[collapsed: Stock Qubes Windows Tools 4.3.0-1 in a Windows 11 qube]

The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md) has the full log, the full-screen screenshots and the run with the PR.

Written with AI assistance: AI models found the bug, ran the tests in a Windows 11 qube on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
