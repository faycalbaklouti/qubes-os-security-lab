A compromised qube that may open URLs in another qube, a Windows qube, can make it start local programs instead of opening a web page. I tested this on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and `C:\Windows\System32\cmd.exe` followed by a NUL byte started an administrator command prompt. The programs run as the logged-on user, who is an administrator in qubes made by `qvm-create-windows-qube`. The attack needs a policy that allows the call or a user who confirms the prompt. The default policy asks, and the prompt doesn't show the URL.

The service passes the request to `ShellExecuteA()` without checking its scheme. It also doesn't add a terminating NUL, so `ShellExecuteA()` can read past the end of the request.

With this change, the service uses the first line of the request and refuses it when it is empty or longer than 4096 bytes. It opens only http://, https:// and ftp:// URLs in any letter case, which are the schemes qubes.OpenURL accepts on Linux. `ShellExecuteA()` puts the URL into the URL handler's command line, so the service also refuses spaces, double quotes, backslashes and bytes outside printable ASCII. A valid URL percent-encodes them, but a URL with a literal space or non-ASCII character is now refused. When `ShellExecuteA()` fails without an error code, the service returns `ERROR_GEN_FAILURE` instead of success.

omeg approved an earlier, larger version of this commit on 10 Dec. This version keeps the same refusals and his `win_perror()` line. It reuses the reader that `main` already uses and checks the request inline, so it changes 39 lines instead of 82. There is one difference: the request ends at EOF as on `main`, not at the first newline. The only caller, `qvm-open-in-vm`, closes its side right after the line.

<details><summary><strong>Testing and verification</strong></summary>

I built it in Release and Debug with the EWDK through qubes-builderv2's local Windows build script, using MSVC `/W4 /WX`, and got no warnings. I replaced only `open-url.exe` in a Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2. From a Fedora qube I sent 22 raw requests and one normal `qvm-open-in-vm` call, in three runs: on stock, with this commit, and on stock again. Web URLs opened in Edge in all three runs, with or without a line end. On stock, four requests started Calculator or an administrator command prompt. With this commit, every request that isn't a plain web URL was refused with exit code 87 and started nothing. I didn't test Windows 10, Windows Server, a full installer built from this branch, or a `ShellExecuteA()` failure for an allowed URL.

Proof with all 23 rows for the three runs, the scripts, the build logs and the binary hashes: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

The Windows qube is `win11` and the caller is `fedora`. Lines are cut short after "bytes" and in the process command lines. The full lines are on the proof page.

Stock Qubes Windows Tools 4.3.0:

```
-- 21 local path of calc.exe + NUL (29 bytes)
   qrexec-client-vm exit code: 0 after 89 ms
CalculatorApp.exe   pid=2656   started=13:40:20 title='Calculator'
-- 22 local path of cmd.exe + NUL (28 bytes)
   qrexec-client-vm exit code: 0 after 90 ms
WindowsTerminal.exe pid=2704   started=13:40:27 title='Administrator: C:\Windows\System32\cmd.exe'
```

This commit:

```
--- fedora: qvm-open-in-vm win11 https://www.qubes-os.org/ (normal use)
   qvm-open-in-vm exit code: 0 after 462 ms
msedge.exe          pid=5364   started=13:48:13 title='www.qubes-os.org - Profile 1 - Microsoft? Edge'
-- 21 local path of calc.exe + NUL (29 bytes)
[20261215.135037.837-6736-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 69 ms
-- 22 local path of cmd.exe + NUL (28 bytes)
[20261215.135044.814-8580-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 67 ms
```

</details>

Fixes QubesOS/qubes-issues#11363

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.
