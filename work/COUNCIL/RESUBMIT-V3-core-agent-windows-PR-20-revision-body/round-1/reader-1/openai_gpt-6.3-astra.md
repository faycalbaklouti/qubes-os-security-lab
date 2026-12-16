1. A compromised qube can use permission to open a URL in a Windows qube to launch a local program there. The fix restricts what the Windows OpenURL service will pass to the shell.

2. Anyone who allows an untrusted qube to open URLs in a Windows qube is affected. The confirmation prompt doesn't show the URL, and the program runs with the logged-on user's privileges, which may include administrator rights.

3. The service validates the first line, limits it to 4096 bytes, accepts only HTTP, HTTPS and FTP URLs, and rejects characters unsafe to pass to the URL handler. It also reports shell execution failures that previously appeared successful.

4. The scheme restrictions match Linux. The character restrictions account for how Windows passes URLs to handlers. Reusing the existing reader keeps the patch smaller, and the only known caller closes its end immediately after sending the URL.

5. I'd check that the request is always NUL-terminated, that reading to EOF doesn't introduce a hang, and that ordinary URLs with percent-encoded spaces and non-ASCII characters still open correctly. I'd also check whether the revised patch needs renewed approval.

6. I would have skimmed or skipped these sentences:

   > Valid URLs percent-encode these characters.

   > Literal spaces and non-ASCII characters are now refused.

   > omeg approved the larger version on 10 Dec.

   > This version keeps the same refusals and his `win_perror()` line but reuses the reader on `main` and checks the request inline, changing 39 lines instead of 82.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the build and the tests in a Windows 11 qube on Qubes OS 4.3.2 without any manual check.

7. Yes. I'd want to see that the revised patch was tested on Windows, that it prevents the demonstrated program launches, and that legitimate URLs still open through the normal Qubes workflow.
