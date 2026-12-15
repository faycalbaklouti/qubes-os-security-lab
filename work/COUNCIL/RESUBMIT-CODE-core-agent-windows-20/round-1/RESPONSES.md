# Round 1 (plan) responses, QubesOS/qubes-core-agent-windows#20

Author: Claude Opus 5.5. Critics with a valid answer: Gemini 4 Carbon, Gemini 4 Neon, GPT 6.3 Astra. The Claude Fable 5.2 critic failed and is not counted.

`git diff --shortstat 02d51a15` of the draft before this round: 1 file, 20 insertions, 1 deletion. After: 1 file, 32 insertions, 6 deletions (commit `0e3485d3`, tree `8405a70b`). The growth restores refusals omeg approved on the posted head (`5c563688`: +72 -10), so it answers C6.3, not a new branch.

## Gemini 4 Carbon

- B1 truncation and embedded NUL: accepted, fixed in `wWinMain()`. `QioReadUntilEof()` now reads up to 4098 bytes into a 4099-byte buffer; the first line (one CR before the LF stripped) is refused when empty or longer than 4096 bytes, and the character check runs over every byte of the line, so a NUL or a bare CR anywhere in it is refused. No helper function.
- B2 order of termination, checks and logging: accepted. Termination and the length check come before `LogDebug()`; every `LogError()` call uses a constant string. The `fwprintf(stderr, buffer)` path in qubes-windows-utils `log.c` is someone else's code and not part of this change; it goes to the tracker as its own note if confirmed.
- B3 links: accepted. PLAN.md cites https://github.com/QubesOS/qubes-core-agent-windows/pull/20 (review 6285063132, approval 6286154797) and https://github.com/QubesOS/qubes-core-agent-windows/pull/21.
- B4 commit message, body, reply: accepted for the commit message (rewritten, no `Co-authored-by`, 44-character subject, style check 0 failures 0 warnings). The PR body is written again by the prose step from FACTS.md (brief, step 4). Reply: rejected; the brief says to leave `reply_file` out when nobody asked for the change, and nobody did on #20 after the approval.
- NB LF and types: kept (LF, `unsigned char` cast, `DWORD` sizes).
- NB build command and caller matrix: accepted. `build.cmd` runs builderv2's `local\build.ps1 <dir> <artifacts> <cfg>`; the lane runs that same script in Release. The live matrix uses `qvm-open-in-vm` from a Fedora qube plus raw `qrexec-client-vm` requests (list below).
- NB prose faults: noted for the prose step; PLAN.md is internal.

## Gemini 4 Neon

- B1 truncation, NUL, bare CR: accepted, same fix as Carbon B1.
- B2 must-keep-working list and matrix: accepted. Must keep working: `qvm-open-in-vm <win> https://...` opens the default browser; http and ftp URLs; uppercase scheme; LF, CRLF and no line ending; only the first line used; a 4096-byte URL accepted. Refused: empty, newline only, 4097-byte URL, NUL after an https prefix, bare CR, quote, backslash, space, non-ASCII, `file://`, local paths. Run on stock QWT 4.3.0-1, this branch, and stock again.
- NB `LogDebug()` order: done.
- NB commit hygiene: done (single commit, trailer dropped, LF, `<qubes-io.h>` kept, `<string.h>` added, `Fixes` line last).
- NB links and reply: links added; reply see Carbon B4. omeg's `err` line is kept, so there is nothing to explain.

## GPT 6.3 Astra

- B1 truncated URLs: accepted, fixed (Carbon B1).
- B2 completion without EOF: rejected with evidence. `main` already waits for EOF with `QioReadUntilEof()`. The only caller, `qvm-open-in-vm` (qubes-core-agent-linux `4f3a093e`, `qubes-rpc/qvm-open-in-vm` lines 110-111), runs `printf %s\\n "$1"; exec cat >/dev/null`, which closes its side right after the line, so EOF follows the line. The live run records completion with that caller. PLAN.md now says: the shared reader waits for EOF or a full buffer; the posted reader stopped at the first newline.
- B3 embedded NUL and CR: accepted, fixed. Expected results: embedded NUL refused (exit 87); CR inside the line refused; CRLF accepted; empty line refused.
- B4 omeg's correction: accepted. `DWORD err = win_perror("ShellExecute failed");` and the non-zero status (`err ? err : ERROR_GEN_FAILURE`) stay as approved.
- B5 verification: accepted, matrix above, with completion, exit status and handler result recorded per request.
- NB ownership: kept in `wWinMain()`, constant and log helpers unchanged.
- NB scheme policy wording: accepted; PLAN.md says the handler gets printable ASCII without spaces, quotes and backslashes, citing #20.
- NB cleanup and cast: the `#pragma` cast stays; no `free()` added (the process exits, as on `main`).
- NB review history wording: accepted ("omeg approved `5c563688` after the error-handling change").
- NB problem statement: for the prose step.
- CHOICE B: rejected. Modified C keeps every refusal of the reviewed head and omeg's error handling in 38 changed lines instead of 82, and reuses `QioReadUntilEof()` (repository guide, section 8). The one remaining difference is waiting for EOF, which `main` does and the caller provides (B2).
