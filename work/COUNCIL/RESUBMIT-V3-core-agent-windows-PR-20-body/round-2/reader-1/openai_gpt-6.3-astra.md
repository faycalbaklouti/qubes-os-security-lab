1. A compromised qube can use `qubes.OpenURL` to launch a local program in a Windows qube with the logged-on user's privileges. The patch restricts what the Windows agent passes to `ShellExecuteA()` and fixes how it reports failures.

2. Anyone who allows an affected Windows qube to open URLs from a compromised qube is at risk. The default policy asks for confirmation without showing the URL. In qubes created by `qvm-create-windows-qube`, the program runs as an administrator. A request without a terminating NUL can also cause a read past the input buffer.

3. The service checks the request length, takes the first line, and accepts only HTTP, HTTPS and FTP URLs. It rejects characters that need percent-encoding and reports an error when `ShellExecuteA()` fails without setting one.

4. The scheme list matches the Linux implementation. The character restrictions account for how Windows passes URLs to handlers. Reusing the existing reader keeps the patch small, and the only caller closes its end immediately after sending the line.

5. I'd check that the string passed to `ShellExecuteA()` is always NUL-terminated, including at the 4096-byte limit, and how embedded NULs and additional lines are handled. I'd also check whether ordinary URLs with percent-encoded spaces and non-ASCII characters still open correctly, and whether the change from the approved version affects any callers.

6. I skimmed these sentences:
   - “I tested this on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and `C:\Windows\System32\cmd.exe` followed by a NUL byte started an administrator command prompt.”
   - “Literal spaces and non-ASCII characters are now refused.”
   - “This keeps the refusals and `DWORD err = win_perror(...)` line from the larger version omeg approved on 10 Dec.”
   - “Reusing the reader from `main` and checking the request inline cuts the diff from 82 lines to 39.”

7. Yes. The visible text describes the original failure, but I'd want to see the patched Windows agent reject the same requests and still open legitimate URLs. I'd also want to know whether the tests covered the revised reader.
