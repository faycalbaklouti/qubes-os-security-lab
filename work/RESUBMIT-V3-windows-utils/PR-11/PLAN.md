# Plan: QubesOS/qubes-windows-utils#11 rework (16 Dec 2026)

Problem: pipe servers in windows-utils accept clients from any local account, but give the server no way to see which account sent a request; qrexec-agent needs it (core-agent-windows#19). Our PR adds `QpsGetClientToken()`; its commit has a tool co-author trailer and a message and body written in a Gemini session, so both must be replaced under the 14-15 Dec rules.

## Options for the code

A. Keep the posted tree: capture the client's impersonation token in `QpsReaderThread()` on the first read, store it in `PIPE_CLIENT`, close it in `QpsReleaseClient()`, hand out a duplicate from `QpsGetClientToken()`. Tree `c57ef1d9`, already built with the EWDK and tested live with stock QWT 4.3.0 and with core-agent-windows#19 (12 Dec).
B. Identify the client by process: `GetNamedPipeClientProcessId()` + `OpenProcessToken()` in the caller, no library change. Rejected: qrexec-client-vm writes the request and exits at once, so the process is often gone, and a PID can be reused by another process.
C. Keep A but open the token with `TOKEN_QUERY` only and have the agent use `GetTokenInformation(TokenUser)` + `LookupAccountSidW()`. Rejected: the agent compares the name the way qrexec-wrapper does (`GetUserNameW()` under impersonation); `LookupAccountSidW()` gives other spellings (Microsoft accounts) and needs a domain buffer, which the #19 revision removed on purpose.

Maintainers' preference: the smallest change in the code that owns the state, with the file's own idioms (guide: reuse `QpsGetClient`/`QpsReleaseClient`, no new machinery; omeg's and marmarek's merged PRs are small and focused, #4, #5). A fits; it changes no existing caller or ABI entry.

## Commits

One commit (no unit tests in this repository; CI only builds). New message in the repository's style: `pipe-server:` prefix as in recent history, body with what was missing and why the token is opened with `TOKEN_IMPERSONATE`, bare `QubesOS/qubes-issues#11362` reference (not `Fixes`: the agent change in #19 is the fix). No trailer.

## Body

Written by prose_writer.py from FACTS.md, the diff and maintainer bodies #4, #5, #8: a few sentences of what and why, a bold testing fold of three to five sentences with the decisive lines (stock agent unchanged; with #19 the client's account is used), link to the proof page, `Related to QubesOS/qubes-issues#11362`, and the disclosure sentence added by this lane.

## Proof

Tree unchanged, so the 12 Dec end-to-end record holds; no new live run. The proof page gets a short model-per-step section (new folder for publication), the old folder stays as it is.

Choice: A, one commit with a new message, new body.

After round 1 (GPT 6.3 Astra chose A): the body gets a bold testing fold and one plain fold with the decisive lines, names core-agent-windows#19 as the caller, and says the agent tested was #19's 12 Dec head. Code unchanged.
