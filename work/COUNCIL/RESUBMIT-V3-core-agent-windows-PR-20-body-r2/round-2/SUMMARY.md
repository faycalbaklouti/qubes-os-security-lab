# Council RESUBMIT-V3-core-agent-windows-PR-20-body-r2, round 2 (prose, QubesOS/qubes-core-agent-windows), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body-r2/round-2/cut-body-draft.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this with NUL-terminated requests naming `calc.exe` and `cmd.exe`, which started Calculator and a command prompt whose title starts with `Administrator:`." WITH "NUL-terminated requests naming `calc.exe` and `cmd.exe` started Calculator and a command prompt whose title starts with `Administrator:`."
- REPLACE "The default policy prompts for confirmation, showing the service and both qubes but not the URL." WITH "The default confirmation prompt shows the service and both qubes but not the URL."
- REPLACE "The service now reads only the first line, stopping at the newline without waiting for the caller to close its side." WITH "The service now reads only the first line, stopping at the newline without waiting for EOF."
- REPLACE "It rejects empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL." WITH "It rejects empty lines, lines over 4096 bytes and lines with NUL instead of opening a truncated URL."
- REPLACE "It accepts only `http://`, `https://` and `ftp://`, regardless of case. These match the schemes allowed on Linux." WITH "It accepts only the schemes allowed on Linux (`http://`, `https://` and `ftp://`), in any case."
- REPLACE "With stock `open-url.exe`, the NUL-terminated requests started Calculator and a command prompt whose title starts with `Administrator:`." WITH "With stock `open-url.exe`, the NUL-terminated requests started Calculator and a command prompt."
- REPLACE "It also refused two malformed https requests: one with a double quote, an extra argument and a NUL byte, and one over 4096 bytes." WITH "It also refused two https requests: one with a double quote, an extra argument and a NUL byte, and one over 4096 bytes."
- REPLACE "The NUL byte makes the line invalid, so the service logs it as" WITH "The service logs a line containing NUL as"

### Reader

1. A compromised qube with permission to call `qubes.OpenURL` can start local programs in a Windows qube. The fix restricts requests to web and FTP URLs and checks that the URL can be passed safely to its handler.

2. Someone who approves an OpenURL request can end up launching a program in their Windows qube. The confirmation prompt doesn't show what the caller supplied. The reported examples started Calculator and a command prompt with an `Administrator:` title.

3. The service reads one line without waiting for EOF, rejects empty, oversized or NUL-containing input, and allows only HTTP, HTTPS and FTP URLs. It rejects characters that could interfere with argument handling and reports failure when `ShellExecuteA()` fails without setting an error code.

4. Matching Linux's scheme list keeps the service consistent across platforms. Checking the remaining bytes addresses how Windows passes the URL to the handler's command line. Rejecting malformed requests avoids opening a truncated URL.

5. I'd check whether the character restrictions are sufficient for Windows URL handlers, whether existing callers percent-encode spaces and non-ASCII characters, and how the service handles CRLF and requests at the 4096-byte limit. I'd also check what privileges the command prompt actually had.

6. I skimmed these sentences:
   - “When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. I'd want to see the before and after results on a real Windows qube, including whether ordinary URLs still open through the registered browser. The command prompt's title also makes me want to check the evidence for its privilege level.
