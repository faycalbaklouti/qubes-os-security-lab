1. A compromised qube can use an authorized `qubes.OpenURL` call to launch programs in a Windows qube. The patch restricts what the Windows service accepts before passing the request to the shell.

2. Anyone who allows a compromised qube to open URLs in a Windows qube can inadvertently authorize a program launch. The policy prompt doesn't show the URL. In the tested qube, Calculator and a command prompt both ran as Administrator.

3. The service reads one bounded line, rejects malformed input, and accepts only HTTP, HTTPS and FTP URLs. It rejects characters that could interfere with the handler's command line and reports shell failures even when Windows supplies no error code.

4. `ShellExecuteA()` accepts local paths and registered URI handlers. Restricting schemes matches the Linux service, while the character restrictions address how Windows passes URLs to handlers.

5. I'd check whether the character restrictions are necessary and sufficient for the Windows handlers we support, whether the 4096-byte limit handles CRLF correctly at the boundary, and whether ordinary percent-encoded URLs still open as intended.

6. I skimmed these sentences:
   - “On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0, the request `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and the same request with `cmd.exe` opened a command prompt.”
   - “A refused request exits with `ERROR_INVALID_PARAMETER` (87).”
   - “On `main`, non-ASCII bytes went through the ANSI code page.”

7. Yes. I'd want to see which Windows handlers were tested, whether the original requests were rejected after the fix, and what normal URLs still worked. The disclosure that no step was checked by hand makes the underlying evidence especially relevant.
