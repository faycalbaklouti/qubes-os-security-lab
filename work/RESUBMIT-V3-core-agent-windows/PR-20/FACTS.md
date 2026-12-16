# Facts: QubesOS/qubes-core-agent-windows#20 (revision of 16 Dec 2026)

Everything here is from the final commit `ab69bc769e4fd38d1db6dc7af5ef3ff95c791422` (tree `8e31a0db`, the same tree and message as `feeff706`, from which this sheet was first written), its commit message, the shape review and the proof page. Placement: V visible, T in the bold "Testing and verification" fold, F in a plain fold with decisive lines, X leave out. Write PROOF_URL where the proof link goes; the publisher replaces it.

Title: `open-url: open only http, https and ftp URLs [sec:mid]` (the commit subject plus the tag).

## Security grounds (V, first lines)

Use this first sentence as written (it names the attacker, the boundary between two qubes and the effect, and no code): "A compromised qube that may open URLs in another qube, a Windows qube, can make it start local programs instead of opening a web page." The first paragraph also says what was shown, with the word "tested" ("I tested this on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: ...").

- Attacker: a compromised qube that the qrexec policy allows to call `qubes.OpenURL` in a Windows qube. It controls every byte of the request.
- Effect across the boundary: the Windows qube starts local programs instead of opening a web page.
- The programs start as the logged-on Windows user, an administrator in qubes made by `qvm-create-windows-qube` (UAC off).
- Precondition: a Windows qube with Qubes Windows Tools, and a policy that allows the call or a user who confirms the prompt. The default policy asks, and the prompt doesn't show the URL.
- Shown on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0: `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, and `C:\Windows\System32\cmd.exe` followed by a NUL byte started an administrator command prompt.

## Cause (V, one sentence)

- `open-url.exe` passes the request to `ShellExecuteA(NULL, "open", ...)` without checking its scheme.
- At most one clause: it also doesn't add a terminating NUL, so `ShellExecuteA()` can read past the end of the request (from the code, not observed).

## The change (V, behaviour terms)

- The service uses the first line of the request and refuses it when it is empty or longer than 4096 bytes.
- It opens only `http://`, `https://` and `ftp://` URLs, the schemes `qubes.OpenURL` accepts on Linux, in any letter case.
- It refuses spaces, double quotes, backslashes and bytes outside printable ASCII, because `ShellExecuteA()` puts the URL into the URL handler's command line. A valid URL percent-encodes them.
- When `ShellExecuteA()` fails without an error code, it returns `ERROR_GEN_FAILURE` instead of success.
- Behaviour change a maintainer should know (V, one clause): a URL with a literal space or non-ASCII character that isn't percent-encoded is now refused.

## Why this design (V, one or two sentences)

- omeg approved an earlier, larger version of this commit on 10 Dec (name him without an @-mention). This version keeps the same refusals and his `DWORD err = win_perror(...)` line, but reuses the reader that `main` already uses and checks the request inline: 39 changed lines instead of 82. At most two code names per sentence.
- One difference from the approved version (V or T, one clause): the request ends at EOF as on `main`, not at the first newline; the only caller, `qvm-open-in-vm`, closes its side right after the line.

## Verification (T: the fold holds exactly these five facts, one sentence each, then the proof line; nothing else)

1. Where: only `open-url.exe` was replaced, in a Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2.
2. What ran: from a Fedora qube, 22 raw requests and one normal `qvm-open-in-vm` call, on stock, with this commit, and on stock again.
3. Before: on stock, four requests started Calculator or an administrator command prompt.
4. After, with the normal use: with this commit, web URLs still opened in Edge, and every other request returned exit code 87 and started nothing.
5. Not tested: Windows 10, Windows Server, a full installer built from this branch, and a `ShellExecuteA()` failure for an allowed URL.
6. The proof line: "Proof with all 23 rows of the three runs, the scripts, the build logs and the binary hashes: PROOF_URL".

Proof page only (P), not in the body: the EWDK Release and Debug builds (MSVC `/W4 /WX`, 0 warnings); that web URLs opened with or without a line end; that the `ShellExecuteA()` failure branch is checked by reading the code.

## Decisive lines (F, one plain fold; role names: the Windows qube is `win11`, the caller `fedora`)

Stock Qubes Windows Tools 4.3.0:

```
-- 21 local path of calc.exe + NUL (29 bytes)
   qrexec-client-vm exit code: 0 after 89 ms
CalculatorApp.exe   pid=2656   started=13:40:20 title='Calculator'
-- 22 local path of cmd.exe + NUL (28 bytes)
   qrexec-client-vm exit code: 0 after 90 ms
WindowsTerminal.exe pid=2704   started=13:40:27 title='Administrator: C:\Windows\System32\cmd.exe'
```

This commit:

```
--- fedora: qvm-open-in-vm win11 https://www.qubes-os.org/ (normal use)
   qvm-open-in-vm exit code: 0 after 462 ms
msedge.exe          pid=5364   started=13:48:13 title='www.qubes-os.org - Profile 1 - Microsoft? Edge'
-- 21 local path of calc.exe + NUL (29 bytes)
[20261215.135037.837-6736-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 69 ms
-- 22 local path of cmd.exe + NUL (28 bytes)
[20261215.135044.814-8580-E] wWinMain: refusing to open: not an http(s) or ftp URL
   qrexec-client-vm exit code: 87 after 67 ms
```

(Lines are shortened at the end: the byte dump after "bytes" and the process command lines; the full lines are on the proof page.)

## Trailer (V, last lines)

- `Fixes QubesOS/qubes-issues#11363`
- The disclosure sentence is added after your text by the lane; don't write one.

## Leave out (X)

- How the bug was found, the earlier council rounds, the lab, the model names, the PR's history beyond the one "why this design" sentence, the other 19 rows of the table, and the earlier proof of the first version.
