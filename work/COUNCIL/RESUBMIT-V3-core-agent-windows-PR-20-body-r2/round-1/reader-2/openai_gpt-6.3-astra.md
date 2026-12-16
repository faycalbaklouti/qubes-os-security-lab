1. A qube allowed to open URLs in a Windows qube can use that permission to launch local programs there. The change restricts the Windows service to web and FTP URLs and checks the request before handing it to Windows.

2. Anyone who approves an `OpenURL` request from a compromised qube to a Windows qube can end up running a program in the Windows qube. The confirmation dialog doesn't show what the caller wants to open.

3. The service reads one bounded line, rejects malformed requests, allows only HTTP, HTTPS and FTP, and excludes characters that could interfere with the handler's command line. It also reports launch failures that previously returned success. Spaces and non-ASCII characters now need percent-encoding.

4. The scheme list matches Linux. The additional character restrictions address how Windows passes URLs to registered handlers. Reading through the first newline avoids waiting for the caller to disconnect. The reason for the 4096-byte limit isn't stated.

5. I'd check whether the accepted URLs reach the registered browser as a single argument, whether ordinary URLs with percent-encoded characters still work, and whether the length limit is consistent with existing callers. I'd also want to know whether the command prompt actually ran elevated, since the window title alone doesn't establish that.

6. I would have skimmed these sentences:

   > It strips a trailing CR.

   > When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.

   > On `main`, non-ASCII went through the ANSI code page.

7. Yes. The security impact is clear, but I'd want to see which Windows handlers were tested, what the service rejected after the fix, and whether normal URL opening still worked.
