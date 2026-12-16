# Council RESUBMIT-V3-core-agent-windows-PR-20-body, round 2 (prose, QubesOS/qubes-core-agent-windows), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut body-draft.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 34 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body/round-2/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This restricts which URLs `open-url` will open and limits the length of an input line. The author classifies it as a medium-priority security fix.

2. Not stated.

3. It allows only HTTP, HTTPS and FTP URLs and sets a maximum line length.

4. Not stated.

5. Which inputs are accepted today, who controls them, and what security impact follows? Why retain FTP? What is the length limit, and does the handler reject an overlong URL rather than open a truncated one?

6. None.

7. Yes. I'd want to see that disallowed schemes and overlong URLs are rejected and ordinary URLs still open. No “Testing and verification” section is visible in the supplied text.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body/round-2/cut-body-draft.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It can use that to make the Windows qube start local programs instead of opening a web URL." WITH "It can make the Windows qube start local programs instead of opening a web URL."
- REPLACE "In the tested qube, both ran as the Administrator account." WITH "Both ran as Administrator in the tested qube."
- REPLACE "It also doesn't NUL-terminate the buffer it reads into, which is why the attacker ends the request with a NUL byte." WITH "It doesn't NUL-terminate its input buffer, so the attacker supplies the terminating NUL."
- REPLACE "With this change the service:" WITH "The service now:"
- REPLACE "refuses an empty line, a line longer than 4096 bytes and a line with a NUL byte, instead of opening a truncated URL;" WITH "refuses empty lines, lines over 4096 bytes and lines containing NUL instead of opening a truncated URL;"
- REPLACE "One behaviour change: URLs that contain a space or a non-ASCII byte are now refused and need percent-encoding." WITH "Spaces and non-ASCII bytes in URLs now require percent-encoding."
- REPLACE "I tested on a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, which is built from this PR's base." WITH "I tested in a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, built from this PR's base."
- REPLACE "With stock `open-url.exe`, the requests ending in a NUL byte started Calculator and opened a cmd.exe window." WITH "With stock `open-url.exe`, the NUL-terminated requests started Calculator and opened a command prompt."
- REPLACE "The NUL byte makes the line invalid, so the service logs it as an empty or oversized request." WITH "The service logs the NUL-containing lines as empty or oversized."

### Reader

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
