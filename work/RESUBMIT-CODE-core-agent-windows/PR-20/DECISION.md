# QubesOS/qubes-core-agent-windows#20: decision

Decision: **rewrite, smaller, keeping the reviewed behaviour.** The posted commit was written by Gemini 4 Carbon, and a Gemini model doesn't write what we submit, so the commit is written again by Claude Opus 5.5, which writes code for this lane while Claude Fable 5.2 access is constrained (writer gate, 15 Dec). The rewrite keeps every refusal omeg approved and his error-handling suggestion, in 39 changed lines instead of 82.

## State of the PR when read (15 Dec 2026, snapshot 09:56 UTC, unchanged since 14 Dec 21:05)

- Open, title `open-url: open only http(s)/ftp URLs, bound line length [sec:mid]`, branch `fix/open-url-web-only`, one commit `5c563688` on `main` `02d51a15` (`main` hasn't moved), +72 -10 in `src/qubes-rpc-services/open-url/open-url.c`.
- omeg: CHANGES_REQUESTED on 10 Dec 17:53 UTC ("Looks good overall.") with one suggestion, `DWORD err = win_perror("ShellExecute failed");`; we applied it; APPROVED on 10 Dec 18:49 UTC. No comment or review since.
- Fixes QubesOS/qubes-issues#11363 (open, `pr submitted`, `[sec:mid]`).
- The commit message carries `Co-authored-by: sisyphus-dev-ai`, which the 14 Dec rules drop.
- Attribution (`RESUBMIT-ATTRIB/attribution.json`): patch and text by Gemini 4 Carbon (lane "Expanding Qubes security lab and verification passes", 10 Dec), verification by Claude Opus 5.5 (L7-e2e-windows).

## Owner note (code skill C1.2)

1. Owner: `wWinMain()` in `open-url.c`. It reads the request and is the only caller of `ShellExecuteA()` in the service.
2. Existing helpers: `QioReadUntilEof()` (qubes-windows-utils, already used here), `LogError()`, `win_perror()` (preserves the last error).
3. Sibling: `qubes.OpenURL` in qubes-core-agent-linux reads one line and accepts only `http://`, `https://` and `ftp://`.
4. Places this patch changes: `wWinMain()`.

## What the posted code does, and what I would write

The posted code is correct, and omeg reviewed it. It is larger than the problem needs:

- `ReadUrlLine()` reads one byte per `ReadFile()` call to stop at the newline without waiting for EOF. `main` already reads with `QioReadUntilEof()`, and the only caller, `qvm-open-in-vm`, closes its side right after the line (`printf %s\\n "$1"; exec cat >/dev/null`), so EOF follows the line. The repository guide lists re-implementing `Qio*` under "Avoid".
- `IsAllowedUrl()` and `ReadUrlLine()` are helpers with one caller each (C3.2).
- `free()` before every return and the `INT_PTR` cast change lines the bug doesn't need; the process exits right after.

The rewrite keeps `QioReadUntilEof()` and does the checks inline: read at most 4098 bytes, take the first line (one CR before its LF stripped), refuse it when it is empty or longer than 4096 bytes, NUL-terminate it, then accept only `http://`, `https://` and `ftp://` (case-insensitive, as approved) with no quote, backslash, space, control or non-ASCII byte anywhere in the line. omeg's `DWORD err = win_perror(...)` and the non-zero status stay.

My first draft was smaller still (+20 -1): it opened a URL cut at 4096 bytes and ignored bytes after a NUL. All three critics of council round 1 blocked that, citing omeg's approval of those refusals; they were right, and the draft was revised before any build.

## Why a revision now

- The code must be rewritten under the 14 Dec rules (Gemini-written), and the commit message must lose the tool trailer. Any changed tree asks omeg to look again; a 38-line diff makes that short.
- `git diff --shortstat 02d51a15`: posted head 1 file, 72 insertions, 10 deletions; revision `ff064ef2` (tree `8e31a0db`) 1 file, 33 insertions, 6 deletions.
- Nobody asked for the change after the approval, so the queue item carries no `reply_file` (brief).

## What stays

- The title tag `[sec:mid]` and the security grounds (set by the judge on 14 Dec with the four grounds; nothing here changes them). The PR title may follow the new commit subject, `open-url: open only http, https and ftp URLs`; the judge decides.
- Behaviour on every request of the PR's table: refused with exit 87, as before (re-run on the live qube, see FACTS.md).

## Records

- Plan, council: `PLAN.md`; `COUNCIL/RESUBMIT-CODE-core-agent-windows-20/` (round 1 plan, answered in its RESPONSES.md).
- Proof of the posted head: tracker `proofs/QubesOS__qubes-core-agent-windows__20/` at `65c53602`.

## After council round 2 (15 Dec)

GPT 6.3 Astra's points (the Gemini critics failed): a bare CR at EOF is now refused like any other CR (it was stripped as on the posted head); the buffer is sized to what is read; the comment and the commit message say "the schemes qubes.OpenURL accepts on Linux" and lead with who can do what. Nothing else changed. Final commit `ff064ef2a31b084205bca752202b890c8fb1a9e4`, tree `8e31a0db68ea83db4edcb7db0c7487eb33b067a0`, built with the EWDK in Release and Debug with 0 warnings.
