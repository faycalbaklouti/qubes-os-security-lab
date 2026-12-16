# Council RESUBMIT-V3-core-agent-windows-PR-20-body, round 1 (prose, QubesOS/qubes-core-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 144 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-windows-PR-20-body/round-1/cut-body-draft.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The programs run as the logged-on user, who is an administrator in qubes made by `qvm-create-windows-qube`." WITH "The programs run as the logged-on user, an administrator in qubes made by `qvm-create-windows-qube`."
- REPLACE "The attack needs a policy that allows the call or a user who confirms the prompt." WITH "The attack requires policy approval or user confirmation."
- REPLACE "The service passes the request to `ShellExecuteA()` without checking its scheme. It also doesn't add a terminating NUL, so `ShellExecuteA()` can read past the end of the request." WITH "The service passes the request to `ShellExecuteA()` without checking its scheme or adding a terminating NUL, so the function can read past the request."
- REPLACE "With this change, the service uses the first line of the request and refuses it when it is empty or longer than 4096 bytes." WITH "The service now uses the first line of the request and rejects empty lines or lines longer than 4096 bytes."
- REPLACE "It opens only http://, https:// and ftp:// URLs in any letter case, which are the schemes qubes.OpenURL accepts on Linux." WITH "Like qubes.OpenURL on Linux, it accepts only http://, https:// and ftp:// schemes, regardless of case."
- REPLACE "A valid URL percent-encodes them, but a URL with a literal space or non-ASCII character is now refused." WITH "Valid URLs percent-encode these characters. Literal spaces and non-ASCII characters are now refused."
- REPLACE "omeg approved an earlier, larger version of this commit on 10 Dec. This version keeps the same refusals and his `win_perror()` line. It reuses the reader that `main` already uses and checks the request inline, so it changes 39 lines instead of 82." WITH "omeg approved the larger version on 10 Dec. This version keeps the same refusals and his `win_perror()` line but reuses the reader on `main` and checks the request inline, changing 39 lines instead of 82."
- REPLACE "There is one difference: the request ends at EOF as on `main`, not at the first newline." WITH "Unlike the approved version, this one reads to EOF as on `main`, not to the first newline."
- REPLACE "I built it in Release and Debug with the EWDK through qubes-builderv2's local Windows build script, using MSVC `/W4 /WX`, and got no warnings." WITH "Release and Debug builds with the EWDK and MSVC `/W4 /WX` through qubes-builderv2's local Windows build script produced no warnings."
- REPLACE "From a Fedora qube I sent 22 raw requests and one normal `qvm-open-in-vm` call, in three runs: on stock, with this commit, and on stock again." WITH "From a Fedora qube I sent 22 raw requests and one normal `qvm-open-in-vm` call on stock, with this commit, and on stock again."
- REPLACE "With this commit, every request that isn't a plain web URL was refused with exit code 87 and started nothing." WITH "With this commit, all other requests returned exit code 87 and started nothing."

### Reader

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
