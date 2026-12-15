# Facts for the PR text: QubesOS/qubes-core-agent-windows#20 (revision of 15 Dec 2026)

For the prose step (D1 fact list). Every fact is from the final commit `ff064ef2a31b084205bca752202b890c8fb1a9e4` (tree `8e31a0db68ea83db4edcb7db0c7487eb33b067a0`), its council record and the proof page. Suggested placement: V visible, F fold, P proof page only, X leave out. PROOF_URL is replaced by the publisher with the permalink of `proofs/QubesOS__qubes-core-agent-windows__20-rewrite/README.md`.

## Title

`open-url: open only http, https and ftp URLs [sec:mid]` (the commit subject plus the tag the judge set on 14 Dec; the judge decides whether the title changes from the posted one).

## Symptom (V)

- A qube allowed to call `qubes.OpenURL` on a Windows qube can make that qube start local programs. In the live run with stock Qubes Windows Tools 4.3.0, the request `C:\Windows\System32\calc.exe` followed by a NUL byte started Calculator, `C:\Windows\System32\cmd.exe` followed by a NUL byte started a command prompt titled "Administrator: C:\Windows\System32\cmd.exe", and `file:///C:/Windows/System32/calc.exe` started Calculator (proof table, rows 19 to 22).

## Security grounds (V, first lines of the body, as the judge set them on 14 Dec)

- Attacker: a qube that the qrexec policy allows to call `qubes.OpenURL` in the Windows qube; it controls every byte of the request.
- Boundary: the Windows qube itself. The caller is meant to get a web page opened in the Windows qube's browser, and instead gets programs started there, as the logged-on Windows user (an administrator: qubes made by `qvm-create-windows-qube` have UAC off).
- Precondition: a Windows qube with Qubes Windows Tools, and a policy that allows the call or a user who confirms the prompt.
- Shown: the live run above, on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0.

## Cause (V, one sentence)

- `open-url.exe` passed the request to `ShellExecuteA(NULL, "open", ...)` without checking its scheme, so any path or registered URI type was opened. The 4096-byte buffer had no terminating NUL either, so `ShellExecuteA()` could read past the request (from the code; not observed).

## The change (V, behaviour terms)

- The service uses the first line of the request (one CR before the LF is removed) and refuses it when it is empty or longer than 4096 bytes.
- It opens only `http://`, `https://` and `ftp://` URLs, the schemes `qubes.OpenURL` accepts on Linux, in any letter case.
- It refuses quotes, backslashes, spaces, control characters and non-ASCII bytes anywhere in the line, because `ShellExecuteA()` puts the URL into the URL handler's command line; a valid URL percent-encodes all of them.
- When `ShellExecuteA()` fails without an error code, it returns `ERROR_GEN_FAILURE` instead of success (the line omeg suggested in his review).

## Why this design (V, one or two sentences, only what a maintainer would ask)

- The commit is written again, smaller, with the behaviour omeg approved on 10 Dec: it reuses the repository's reader `QioReadUntilEof()` and does the checks inline in `wWinMain()`, without the two one-caller helpers and the byte-by-byte reader of the approved head (39 changed lines instead of 82).
- Differences from the approved head, all small (F, or one V sentence if the writer finds it needed): the request ends at EOF, as on `main`, instead of at the first LF (the only caller, `qvm-open-in-vm`, closes its side right after the line; the normal call returned in 289 to 462 ms in the live run); a 4096-byte URL with CRLF is accepted (the approved head refused it); a bare CR at the end of the request is refused (the approved head removed it).

## Verification (V, one or two sentences plus the link; table and traces in folds)

- Built with the EWDK through qubes-builderv2's local Windows build script, Release and Debug, MSVC `/W4 /WX`: 0 warnings, 0 errors.
- Run in a Windows 11 26H2 qube (build 26300.9457, stock Qubes Windows Tools 4.3.0, Edge as the browser) on Qubes OS 4.3.2, called from a Fedora 44 qube: 22 requests plus a normal `qvm-open-in-vm` call, on stock, with this commit, and on stock again. Only `open-url.exe` was replaced.
- Result: web URLs (rows 00 to 07) open in Edge in all three runs; with this commit, rows 08 to 22 are refused with exit code 87 and start nothing; on stock (both runs) rows 10 to 18 open Edge with whatever follows the URL, rows 19 to 22 start Calculator or the administrator command prompt, and rows 08 and 09 (empty request, LF only) fail with 87 and 2. Table: PROOF_URL (README, "Results"); folds: `traces.md` in the proof folder.

## Limits (V: at most one)

- A URL with a literal space or non-ASCII character that isn't percent-encoded is now refused.
- Not tested (P): Windows 10 and Windows Server; a full installer built from this branch.

## References (V, trailer)

- `Fixes QubesOS/qubes-issues#11363`
- omeg's review with the suggestion: https://github.com/QubesOS/qubes-core-agent-windows/pull/20#pullrequestreview-6285063132; his approval of the earlier head: https://github.com/QubesOS/qubes-core-agent-windows/pull/20#pullrequestreview-6286154797 (X in the body; for the judge).
- Linux `qubes.OpenURL` (qubes-core-agent-linux `qubes-rpc/qubes.OpenURL`): accepts only `http://`, `https://`, `ftp://` (X, or one clause).

## Models used (V, the line before `Written with AI assistance.`)

From the lane and council records: finding: no model is recorded for it (`RESUBMIT-ATTRIB/attribution.json` lists none); verification: Claude Opus 5.5 (the earlier head in lane L7-e2e-windows, this commit in this lane); patch: Claude Opus 5.5 (this commit; the earlier head by Gemini 4 Carbon is replaced); review: Gemini 4 Carbon, Gemini 4 Neon and GPT 6.3 Astra (council rounds 1 to 4); text: Claude Opus 5.5 (commit message and this fact list) and the model of the prose step for the body.

Suggested line: `Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by <prose model> and Claude Opus 5.5 (commit message).` The finding model isn't recorded; the prose step decides how to say that.
