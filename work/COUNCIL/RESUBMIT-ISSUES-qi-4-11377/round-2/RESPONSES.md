# Responses to round 2, RESUBMIT-ISSUES-qi-4-11377 (QubesOS/qubes-issues#11377)

Round 2 is incomplete: Gemini 4 Neon and Gemini 4 Carbon timed out (900 s), so only GPT 6.3 Astra gave a valid critique. It has no blocking point and the verdict "ready after the non-blocking changes". I applied its points, written by Claude Opus 5.5 (15 Dec), and the item goes to round 3.

## Non-blocking points (GPT 6.3 Astra)

- "The call is refused" can suggest a policy decision, but the daemon exits while reading the request. Fixed: "The client reports `Request refused`, and the `qrexec-daemon` for that qube exits in dom0."
- The cause paragraph conflated the header with the payload and repeated the daemon's behaviour. Fixed: "In 4.3.15 the agent already sends a large request in pieces (QubesOS/qubes-core-qrexec#244). The daemon still reads the whole request with one `libvchan_recv()` call and exits when that call fails." I checked #244 in the repository: it merges dbc3ac8, and its cherry-pick 0a3835f is in v4.3.15.
- "I didn't test that direction" was broader than the proof's limit. Fixed: "but I didn't test commands longer than 4 KiB from dom0 to a qube."
- The starting state wasn't stated. Fixed. The steps now open with "Run these in dom0. The qube names `caller` and `target` and the policy file of step 2 must not be in use yet."
- Actual repeated the commands. Fixed: Actual shows the four output lines of step 3 and the error line of step 4 without the commands, and the fold keeps the full run.

## Choice

GPT chose B. Kept: one fold with my clean run.

Model line: GPT 6.3 Astra is already named. Neon and Carbon gave no valid review in this round, so nothing changes.
