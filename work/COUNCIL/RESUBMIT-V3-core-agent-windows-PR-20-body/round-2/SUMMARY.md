# Council RESUBMIT-V3-core-agent-windows-PR-20-body, round 2 (prose, QubesOS/qubes-core-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft-r2.md: openai/gpt-6.3-astra | 7 cuts applied, 1 not found | - | - | 34 s |
| reader body-draft-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body/round-2/cut-body-draft-r2.md` (7 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "It also doesn't add a terminating NUL, so `ShellExecuteA()` can probably read past the end of the request." WITH "Without a terminating NUL, `ShellExecuteA()` may read past the request."
- REPLACE "With this change, the service uses the first line of the request. It refuses the request when it is empty or longer than 4096 bytes." WITH "The service now uses the first line and refuses empty requests or requests longer than 4096 bytes."
- REPLACE "It opens only `http://`, `https://` and `ftp://` URLs, in any letter case, which are the schemes `qubes.OpenURL` accepts on Linux." WITH "It accepts only `http://`, `https://` and `ftp://`, ignoring case. These are the schemes `qubes.OpenURL` accepts on Linux."
- REPLACE "A valid URL percent-encodes these characters. As a result, a URL with a literal space or non-ASCII character is now refused." WITH "These characters need percent-encoding. Literal spaces and non-ASCII characters are now refused."
- REPLACE "omeg approved an earlier, larger version of this commit on 10 Dec. This version keeps the same refusals and his `DWORD err = win_perror(...)` line." WITH "This keeps the refusals and `DWORD err = win_perror(...)` line from the larger version omeg approved on 10 Dec."
- REPLACE "It reuses the reader that `main` already uses and checks the request inline, so it changes 39 lines instead of 82." WITH "Reusing the reader from `main` and checking the request inline cuts the diff from 82 lines to 39."
- REPLACE "There is one difference from the approved version: the request ends at EOF, as on `main`, not at the first newline." WITH "Unlike the approved version, this reads to EOF as on `main`, not to the first newline."

### Reader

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
