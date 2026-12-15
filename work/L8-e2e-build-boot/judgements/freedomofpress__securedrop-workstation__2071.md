# Clarity judgement: freedomofpress/securedrop-workstation#2071

Live state checked 12 Dec: PR open, head `9f77268572f4`, no comments or reviews, so nothing is quoted and the body can change freely. Diff = 3 changes in `copy_pub_key_to_usb` (prefix check on the unquoted path, UTF-8 decode, `USB drive unmounted` message). Proof folder at `dd8fe1cf`: README, raw log (8.9 KB, no ANSI escapes), 3 PNGs (1024x768 full dom0 screen, real, content matches captions; all return 200).

## Verdict on the planned body: good base, one factual problem, applied fixes

Kept: `Fixes #2070`, `## Test plan`, `## Checklist`, `Written with AI assistance.` last. Opening covers all 3 fixes in plain words. No bold-headed bullets, no em dashes. Screenshots embedded via `raw/dd8fe1cf.../shots/...`. Untested scope (loop-setup instead of sys-usb passthrough, no sd-admin export, no unit test) is stated.

Problem (fixed): the table's Stock column claimed results for `CLÉ`, `USBDISK` and `/home/user/Documents`, but the live log ran only `USB DISK` on the stock build. "ASCII decode stripped É", "Printed Failed to unmount drive" and "Rejected (rc=1)" were inferred from the code, not observed. The final body marks those cells "not run", says only `USB DISK` ran on stock, says the rest follows from the diff, and keeps the earlier stub-qube test from the current live body (space, apostrophe, `$`/`;`, non-ASCII refused before, exported after). That test also covers the shell-character cases the live run did not.

Other changes:
- Split the 70-word environment sentence into short sentences. Moved the untested scope into its own paragraph so it's easy to find.
- Traces: trimmed the rpm progress bars and systemd symlink lines (with their `→` arrows) and the screenshot `ls` listing at the end, each marked `[... trimmed, see raw log]`. Every other line was checked verbatim against the raw log. Replaced the three repeated "Raw log" links with one link after the folds. The 3 folds stay because each is a distinct run (before, after, regression).
- Summaries shortened. "This PR" replaces "PR #2071" in visible prose.

Left as is, for a later recapture if desired: the screenshots' top panel shows a lab qube name (`e2e-l7-c102base`) in the taskbar. It's a minor internal name. It doesn't confuse the point and isn't a secret, so not worth a recapture just for this.

Final body: `freedomofpress__securedrop-workstation__2071.final-body.md` (9.2 KB, 3/3 balanced folds, 0 em dashes, 0 ANSI).
