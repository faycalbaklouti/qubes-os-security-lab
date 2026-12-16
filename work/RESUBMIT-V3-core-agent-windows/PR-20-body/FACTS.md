# Facts: QubesOS/qubes-core-agent-windows#20 at head 5c563688 (body only)

PR https://github.com/QubesOS/qubes-core-agent-windows/pull/20, branch `fix/open-url-web-only`, base `main` (`02d51a15`). Head `5c563688657892d5c1a22113f1dbcbfcf3779dec`, one commit, "open-url: open only http(s)/ftp URLs, bound line length". The maintainer (omeg) suggested one line on 10 Dec, which is in this head, and approved it the same day. Only the description is new. The title stays as it is: `open-url: open only http(s)/ftp URLs, bound line length [sec:mid]`.

Every fact below comes from the diff, the commit message or the proof page, which tested exactly this head. Placement: V visible, T in the bold "Testing and verification" fold, F in a plain fold with the decisive lines, X leave out.

## Security grounds (V, first paragraph, before any code name)

- Attacker: a compromised qube that the qrexec policy allows to call `qubes.OpenURL` on a Windows qube. It controls every byte of the request.
- Effect across the boundary between the two qubes: the permission is meant to open a web URL, but the Windows qube starts local programs instead.
- Precondition: a Windows qube with Qubes Windows Tools, and a policy that allows the call or a user who confirms the prompt. The default policy asks. The URL travels in the service's input, so the prompt shows the service and the two qubes but not the URL.
- What was shown (V, one short clause, no versions and no test steps; those are in T): requests naming `calc.exe` and `cmd.exe`, each ending in a NUL byte, started Calculator and a command prompt whose title starts with `Administrator:`.
- Say nothing about the account Calculator ran under (nothing shows it), and don't say "both" ran as Administrator. The title prefix is what the screenshot shows; don't infer more from it.

## Cause (V, one or two sentences)

- `open-url.exe` passes the request to `ShellExecuteA(NULL, "open", ...)` with no check on the scheme, so any path or URI handler can be "opened".
- It reads up to 4096 bytes into a 4096-byte buffer and doesn't add a terminating NUL. So the caller ends its request with a NUL byte. Without one, the path is followed by uninitialized heap bytes (on the proof page, the `file:///` request without a NUL failed with error 0x2; don't generalize from that one run).

## The change (V, behaviour terms; the diff shows the rest)

- The service reads the first line only. It stops at the newline without waiting for the caller to close its side, and strips a trailing CR.
- It refuses an empty line, a line longer than 4096 bytes and a line with a NUL byte, instead of opening a truncated URL.
- It opens only `http://`, `https://` and `ftp://` URLs, in any letter case, which matches `qubes.OpenURL` on Linux.
- It refuses spaces, double quotes, backslashes and bytes outside printable ASCII. The reason: `ShellExecuteA()` puts the URL into the URL handler's command line, and these characters could split or end its argument.
- When `ShellExecuteA()` fails without an error code, the service returns `ERROR_GEN_FAILURE` instead of success.
- A refused request exits with code 87 (F only: the After fold shows it; not in the visible text).
- Behaviour change a maintainer should know (V, one clause): URLs that contain a space or a non-ASCII byte are now refused. They need percent-encoding. On `main`, non-ASCII went through the ANSI code page.
- The scheme check is a prefix check plus the byte check above, not a full URL parser.

## Why this design (V, one sentence, only if it helps)

- It allows the same three schemes as `qubes.OpenURL` on Linux (`qubes-core-agent-linux`, `qubes-rpc/qubes.OpenURL`: `http://*|https://*|ftp://*`). Don't claim more than the schemes are the same.
- Don't explain that the code is unchanged since the approval, and don't tell the PR's history.

## Verification (T: four or five sentences, then the screenshots and the proof line)

1. Where: a Windows 11 qube on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1, which is built from this PR's base. Only `open-url.exe` was replaced, with a build of this head (EWDK, qubes-builderv2's local build script).
2. What ran: a Fedora qube sent raw `qubes.OpenURL` requests with `printf '<request>' | qrexec-client-vm <windows qube> qubes.OpenURL`.
3. Before: with stock `open-url.exe`, the requests ending in a NUL byte started Calculator and opened a command prompt whose title starts with `Administrator:`.
4. After: with this head, the service refused the local paths and the `file:///` URLs, with or without a NUL byte. It also refused two malformed https requests: one with a double quote, an extra argument and a NUL byte, and one over 4096 bytes. The last two are https URLs, so don't count them among requests that aren't http(s) or ftp URLs. https URLs still opened Edge. qubes.VMShell, file copy and the seamless GUI kept working (the test uses them).
5. Not tested: Windows 10 or Server, and a full Qubes Windows Tools installer built from this branch.
6. Proof line: "The proof page has the requests, the logs, the binary hashes and the full screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/README.md" (the page is already published at that commit).

Screenshots (T, one pair, both full dom0 screens, already checked; on the proof page):
- Before, stock: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/pr20-before-stock-final/screen.png (two Calculator windows and a cmd.exe window titled `Administrator: C:\Windows\System32\cmd.exe` from the Windows qube, started by the requests that end in a NUL byte)
- After, this head: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-agent-windows__20/pr20-after-pr20-gui/screen.png (only Edge with the two https pages; the qube has no network, so Edge shows its offline page)

## Decisive lines (F: three plain folds, before, after, normal use; the raw logs name lab qubes, which are replaced here by role names, the Windows qube `win11` and the caller `fedora`)

Each fold starts with the command that sent every request in it, from the test script, then the log lines below it, which show each payload:

```
$ printf "$payload" | qrexec-client-vm win11 qubes.OpenURL
```

Fold 1, before, stock `open-url.exe` (run of 12 Dec, `pr20-before-stock-final/run.log`):

```
-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
   qrexec-client-vm exit code: 0
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
   qrexec-client-vm exit code: 0
--- processes and markers in win11 after the calls
CalculatorApp  pid=7856   started=12:57:33 title='Calculator'
cmd            pid=9192   started=12:57:36 title=''
```

Fold 2, after, this head (run of 12 Dec, `pr20-after-pr20-gui/run.log`):

```
-- local path of calc.exe + NUL
   payload (printf format): C:\\Windows\\System32\\calc.exe\0
[20261212.120816.335-3524-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
-- local path of cmd.exe + NUL
   payload (printf format): C:\\Windows\\System32\\cmd.exe\0
[20261212.120816.403-3988-E] wWinMain: empty or oversized URL request
   qrexec-client-vm exit code: 87
```

Fold 3, normal use, this head (same run):

```
-- https URL (normal use)
   payload (printf format): https://www.qubes-os.org/
   qrexec-client-vm exit code: 0
-- https URL + newline (normal use)
   payload (printf format): https://www.qubes-os.org/doc/\n
   qrexec-client-vm exit code: 0
--- processes and markers in win11 after the calls
msedge         pid=8256   started=12:08:14 title='www.qubes-os.org and 1 more page - Profile 1 - Microsoft? Edge'
```

(The NUL byte makes the line invalid, and the service logs that as "empty or oversized URL request". At most one clause on this, in the fold.)

## Trailer (V, last lines)

- `Fixes QubesOS/qubes-issues#11363`
- The disclosure sentence is added by the lane, which appends it before the prose round so the round reviews the exact text that ships; don't write one.

## Leave out (X)

- The `release4.3` cherry-pick (not on the proof page), how the bug was found, the review history, the unpushed rewrite, the earlier stock run, lab and host names, model names, Xen and kernel versions, the other four rows of the request table.
