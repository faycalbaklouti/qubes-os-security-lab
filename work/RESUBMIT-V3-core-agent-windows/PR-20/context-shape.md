# Context for the shape round: QubesOS/qubes-core-agent-windows#20 (open-url)

What the PR fixes: in a Windows qube with Qubes Windows Tools, `qubes.OpenURL` runs `open-url.exe`, which passed the bytes sent by the calling qube to `ShellExecuteA(NULL, "open", ...)` with no scheme check and no terminating NUL. A request like `C:\Windows\System32\calc.exe` plus a NUL byte started Calculator; `cmd.exe` plus NUL started an administrator command prompt (UAC off, as `qvm-create-windows-qube` sets it). Fixes QubesOS/qubes-issues#11363.

History of the PR:
- Posted head `5c563688` (+72 -10) added two helpers (`IsAllowedUrl()`, `ReadUrlLine()`, a byte-by-byte `ReadFile()` loop that stops at LF), `free()` calls and an `INT_PTR` cast.
- omeg, review of 10 Dec 17:53 UTC: "Looks good overall." with one suggestion on the `ShellExecuteA()` failure branch: `DWORD err = win_perror("ShellExecute failed");`. Applied. omeg approved on 10 Dec 18:49 UTC. Nothing since.
- That commit was written by a model whose code we no longer submit, so it is rewritten. The tree under review (`8e31a0db`, +33 -6) keeps the same refusals and omeg's line, reuses `QioReadUntilEof()` as `main` does, and checks the first line inline in `wWinMain()`.

Behaviour differences from the approved head (all intended):
- The request ends at EOF as on `main`, instead of at the first LF. The only caller, `qvm-open-in-vm` on Linux, closes its side right after the line; the normal call returned in 289 to 462 ms in the live run.
- A 4096-byte URL followed by CRLF is accepted (the approved head refused it); a bare CR at the end of the request is refused (the approved head removed it).

Verification already done on this exact tree (commit `ff064ef2`, same tree): EWDK build, Release and Debug, MSVC `/W4 /WX`, 0 warnings; Windows 11 qube with stock Qubes Windows Tools 4.3.0 on Qubes OS 4.3.2, 22 requests plus a normal `qvm-open-in-vm` call, on stock, with this commit and on stock again. Web URLs open in Edge in all three runs; with this commit every other request is refused with exit code 87; on stock four requests started Calculator or an administrator command prompt.

An earlier council on this tree (round 4, shape) returned `ship` from three critics. Since then only the commit message changed (the cause sentence about the NUL no longer contradicts its example); the tree is the same.

The repository has no unit tests or test fixtures (repository guide, section 3); CI builds only.
