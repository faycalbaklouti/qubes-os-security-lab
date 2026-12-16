1. A compromised qube with permission to call `qubes.OpenURL` can start local programs in a Windows qube. The fix restricts requests to web and FTP URLs and checks that the URL can be passed safely to its handler.

2. Someone who approves an OpenURL request can end up launching a program in their Windows qube. The confirmation prompt doesn't show what the caller supplied. The reported examples started Calculator and a command prompt with an `Administrator:` title.

3. The service reads one line without waiting for EOF, rejects empty, oversized or NUL-containing input, and allows only HTTP, HTTPS and FTP URLs. It rejects characters that could interfere with argument handling and reports failure when `ShellExecuteA()` fails without setting an error code.

4. Matching Linux's scheme list keeps the service consistent across platforms. Checking the remaining bytes addresses how Windows passes the URL to the handler's command line. Rejecting malformed requests avoids opening a truncated URL.

5. I'd check whether the character restrictions are sufficient for Windows URL handlers, whether existing callers percent-encode spaces and non-ASCII characters, and how the service handles CRLF and requests at the 4096-byte limit. I'd also check what privileges the command prompt actually had.

6. I skimmed these sentences:
   - “When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. I'd want to see the before and after results on a real Windows qube, including whether ordinary URLs still open through the registered browser. The command prompt's title also makes me want to check the evidence for its privilege level.
