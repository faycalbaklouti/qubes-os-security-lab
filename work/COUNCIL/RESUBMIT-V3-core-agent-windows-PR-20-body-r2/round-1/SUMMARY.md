# Council RESUBMIT-V3-core-agent-windows-PR-20-body-r2, round 1 (prose, QubesOS/qubes-core-agent-windows), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |
| cut body-draft.md: openai/gpt-6.3-astra | 11 cuts applied, 1 not found | - | - | 39 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body-r2/round-1/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This restricts which URLs `open-url` will open and limits the length of an input line. The title classifies it as a medium-priority security fix.

2. Not stated.

3. It allows only HTTP, HTTPS and FTP URLs and imposes a line length limit.

4. Not stated.

5. Which inputs cause a security problem, and who can supply them? What is the length limit, how are oversized lines handled, and will existing callers lose functionality?

6. None. The title is the only visible text.

7. Yes. I'd want to see that disallowed schemes and oversized inputs are rejected and that ordinary URLs still open. No “Testing and verification” section is visible here.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body-r2/round-1/cut-body-draft.md` (11 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "A compromised qube that the qrexec policy allows to call `qubes.OpenURL` on a Windows qube controls every byte of the request, and it can make the Windows qube start local programs instead of opening a web URL." WITH "A compromised qube allowed by qrexec policy to call `qubes.OpenURL` on a Windows qube controls every request byte. It can make the Windows qube start local programs instead of opening a web URL."
- REPLACE "I showed this with requests naming `calc.exe` and `cmd.exe`, each ending in a NUL byte: they started Calculator and a command prompt whose title starts with `Administrator:`." WITH "NUL-terminated requests naming `calc.exe` and `cmd.exe` started Calculator and a command prompt whose title starts with `Administrator:`."
- REPLACE "The default policy asks. The prompt shows the service and the two qubes but not the URL." WITH "The default policy prompts for confirmation, showing the service and both qubes but not the URL."
- REPLACE "It also doesn't terminate the buffer it reads into, so the caller ends the request with a NUL byte." WITH "It doesn't terminate the buffer, so the caller supplies the final NUL byte."
- REPLACE "With this change the service reads only the first line. It stops at the newline without waiting for the caller to close its side, and it strips a trailing CR." WITH "The service now reads only the first line, stopping at the newline without waiting for the caller to close its side. It strips a trailing CR."
- REPLACE "It refuses an empty line, a line longer than 4096 bytes and a line with a NUL byte instead of opening a truncated URL." WITH "It rejects empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL."
- REPLACE "It opens only `http://`, `https://` and `ftp://` URLs, in any letter case. Those are the same schemes that `qubes.OpenURL` allows on Linux." WITH "It accepts only `http://`, `https://` and `ftp://`, regardless of case. These match the schemes allowed on Linux."
- REPLACE "One behaviour changes: URLs that contain a space or a non-ASCII byte are now refused and need percent-encoding." WITH "URLs with spaces or non-ASCII bytes now require percent-encoding."
- REPLACE "I tested on a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, which is built from this PR's base. I replaced only `open-url.exe`, with a build of this head." WITH "I tested a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, built from this PR's base. I replaced only `open-url.exe` with a build of this head."
- REPLACE "With stock `open-url.exe`, the requests ending in a NUL byte started Calculator and a command prompt whose title starts with `Administrator:`." WITH "With stock `open-url.exe`, the NUL-terminated requests started Calculator and a command prompt whose title starts with `Administrator:`."
- REPLACE "With this head, the service refused the local paths and the `file:///` URLs, with or without a NUL byte." WITH "This head rejected local paths and `file:///` URLs with or without a NUL byte."

### Reader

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
