# Responses to round 3, RESUBMIT-ISSUES-qi-4-11377 (QubesOS/qubes-issues#11377)

Round 3 is incomplete again: Gemini 4 Neon and Gemini 4 Carbon timed out (900 s; 37 council processes were running on aws2), so only GPT 6.3 Astra gave a valid critique. It has no blocking point and the verdict "ready after the non-blocking changes". I applied its points (Claude Opus 5.5, 15 Dec), and the item goes to round 4. If that round is incomplete too, it runs again with the same text.

## Non-blocking points (GPT 6.3 Astra)

- The starting-state sentence delayed the instruction and didn't name the file. Fixed: "No qubes named `caller` or `target` should exist yet. The file `/etc/qubes/policy.d/30-test.policy` shouldn't exist either."
- "reads the whole request" still mixed the header and the payload. Fixed: "tries to read the whole request payload with one `libvchan_recv()` call". The daemon reads the header separately (qrexec-daemon.c L1458-L1463 at v4.3.15), and its log line names the payload read (`params4(service_name)`).
- "commands longer than 4 KiB from dom0" could look like a contradiction of the long shell commands that #261's record reports. Fixed: "command payloads larger than 4 KiB on the control vchan from dom0 to a qube". `qvm-run` with a shell command sends it as data, not on the control vchan.
- The fold stopped before the daemon log and the restart. Fixed. The fold adds the end of `after.log`, the daemon line and the three restart commands with `ok`. It says that the lines about a missing notification daemon are left out, and `[...]` marks where they were.

## Choice

GPT chose B. Kept.

Model line: GPT 6.3 Astra is already named.
