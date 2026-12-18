# Responses to round 2 (GPT 6.3 Astra), capture kit

Author: Claude Opus 5.5. Round 3 is the last round; the code below is what round 3 reviews.

## Blocking

1. A crafted name like `chrome://browser/content/a.js?x= (resource://gre/PrivateClinic:4567)` passed as a browser location. Accepted, fixed in `js()`. A JavaScript location is kept only when its file name is one of the files in Tor Browser's own `omni.ja` archives (`~/.tb/tor-browser/Browser/omni.ja` and `browser/omni.ja`, read with zipfile), or exactly `self-hosted` or `[System Principal]`. If the archives can't be read, every JavaScript location becomes `<redacted>`. A `?` or `#` anywhere in the frame name drops the coordinates. The harness fixture now ships its own `omni.ja` files, and `Secret Title (chrome://fake.js:1:2)` and the critic's example must both become `<redacted>`.
2. A frame name with a newline raised AttributeError. Accepted: the patterns use DOTALL and an unmatched name returns `<redacted>`; the fixture has a two-line label that must become `<redacted>` while the report succeeds.
3. A signal between `kill` and the phase update. Accepted: each signal and its phase update run in `critical()`, which defers HUP, INT and TERM until both are done and then exits with the deferred status, so the exit trap sees the true phase (exactly one USR1 and one USR2 when the start worked). The harness interrupts at both boundaries through a stand-in that delivers SIGTERM to the kit from inside its own signal handler, and requires exactly `usr1 usr2`.
4. `SECONDS` has whole-second steps. Accepted: the window is measured in hundredths of a second from `/proc/uptime` (monotonic), ends no earlier than 20 s after the save signal, and closes with a final checked deletion. Harness case with a second write 19.5 s after the signal.
5. Failed deletion taken for absence. Accepted: the result of every `rm -f` is checked; the old profile must be removed before recording, and the final deletion must succeed before the report is published; the exit trap reports a failed deletion and turns a 0 status into 1. Harness cases: Downloads not accessible (stops before recording) and a profile the kit can't delete (no report, exit 1, message names the file).
6. Symbolizer names `.` and `..` and short `addr2line` output. Accepted: one `debug_file()` used by both modes takes only a name that starts with a letter or digit and only a regular file in the debug folder; one `addr2line()` returns nothing for offsets it got no answer for, so they stay unresolved. The raw-profile mode now uses the same two helpers. Harness case covers `.`, `..`, paths, malformed offsets, a real debug file with an incomplete answer and the raw-profile mode.
7. Harness cases that could pass without the behaviour. Accepted: each case declares its exact signal sequence (ready excluded), including the number of writes; the wait for writes must succeed; the no-samples case checks its stderr line.

## Non-blocking

1. Split between capture script and symbolizer: kept; the symbolizer now has one lookup and one command-result path.
2. "About 5 s": the kit header and README say about 5 seconds.
3. The 60 s wait: the message now says "within about 60 s".
4. Unchecked snapshot writes: each snapshot redirect is checked and stops the script if `$work` can't be written; a thread that disappears is still skipped inside `threads()`.
5. Report contents: kept as is; the texts ask the user to read the report before posting and don't call it free of private information.
6. `pgrep` lookup in the harness: only exit status 1 (no match) counts as an unused UID; anything else stops.
7. to 9. Wording: the kit header and README now say "watches the threads for about 5 seconds", "checks for new copies for 20 seconds after requesting the save; Tor Browser can write another copy later if it recovers", and describe the kept JavaScript locations as the files of the browser's own archives.
