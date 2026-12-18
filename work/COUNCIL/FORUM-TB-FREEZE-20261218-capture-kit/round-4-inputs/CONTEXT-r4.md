# Capture kit, round 4 (needs GRANT-ROUND-4 from the orchestrator): what changed since round 3

Round 3 (GPT 6.3 Astra) had 3 blocking points; round-3/RESPONSES.md answers each (copied at the end of this file). The council allows 3 rounds, so this round runs only if the orchestrator writes GRANT-ROUND-4 in the item's folder. This round reviews the final files: tb-freeze-capture.sh, tbf_symbolize.py (unchanged since round 3) and kit_test.py. since-round-3.diff is the change in this round; capture-kit.diff is the change against the version the verifier reviewed. kit-test-output.txt is the full harness run on this exact version; kit-test-on-round-3-version.txt runs the three new cases on the round-3 version, where they fail. live/ has the healthy and synthetic-spin runs of this exact version on bare-metal Qubes OS 4.3.2; thread-names-15s.txt and thread-names-60s.txt are the source of the thread-name list.

## What changed in the code

- JavaScript frames keep only the file name (never the folders) and the position, and only when the file name is one of the files in Tor Browser's omni.ja archives; self-hosted and [System Principal] stay as exact names. A "?" or "#" anywhere in the frame name drops the position.
- save() records the phase right after the signal and reads /proc/uptime in the shell itself (now_cs, no subshell); the window in remove_profile() reads the clock the same way.
- Thread snapshots hold only thread ID, state, user and system time. The report reads the name of each printed thread from /proc as bytes and prints it only when, with digits removed, it is one of 55 names collected from the parent process of a healthy Tor Browser 16.0.4; otherwise <redacted>, or (exited).
- Libraries keep their names only when the profile's path is under /lib, /lib64, /usr/lib, /usr/lib64 or the browser's folder, or for the vDSO; otherwise their frames become <redacted> and they are left out of the library list. Build IDs are printed only when they are hex. All 137 libraries of the real raw profile pass.
- main_status() returns the status of its write.
- Harness: new cases odd-thread-names and int-to-group-at-clock-read; fixture with the round-3 path examples, libraries from a home folder and /tmp, and a non-hex build ID; a gcc that fails is a failure.

## Round 3 answers (copy of round-3/RESPONSES.md)

Author: Claude Opus 5.5. Round 3 was the last round the council allows. The item is held for the orchestrator with these answers; the fixes below are made and tested, and they need a granted round 4 before the kit is published.

### Blocking

1. Private folder names in a kept JavaScript path (`resource://gre/PrivateClinic/browser.js`). Accepted, fixed in `js()`: the report now keeps only the file name, never the path, and only when that name is one of the files in Tor Browser's `omni.ja` archives. So the critic's example becomes `js:browser.js`, and `resource://gre/PrivateClinic/modules/Foo.sys.mjs:12:3` becomes `js:Foo.sys.mjs:12:3`. Both are in the harness fixture, whose leak check fails on "private" and "clinic" anywhere in the report.
2. An interrupt that kills the clock subshell before the phase is recorded. Accepted: `save()` sets `phase=saving` right after the signal is sent and reads `/proc/uptime` in the shell itself (`now_cs`, no subshell), so an interrupt can no longer leave the phase at "recording". The remaining window reads the clock the same way. New harness case `int-to-group-at-clock-read`: a `read` function given through `BASH_ENV` sends SIGINT to the kit's whole process group at the clock read after the save signal. The case requires exactly `usr1 usr2 written` and exit 130. On the round-3 version it gets `usr1 usr2 usr2`, the double save that was found (`kit-test-on-round-3-version.txt`).
3. Thread names. Accepted: the snapshots no longer hold names, only thread ID, state and CPU times. The report reads each printed thread's name as bytes and keeps it only if, with digits removed, it is on a list of 55 names. The list was collected from the parent process of a healthy Tor Browser 16.0.4 in a fresh Whonix-Workstation 18 disposable, 15 s and 60 s after start (`thread-names-*.txt`). Any other name becomes `<redacted>`. New harness case `odd-thread-names`: threads named `PrivateClinic`, `Private\nClinic`, `Clinic\xc3` and `FSBroker1234` spin in the stand-in. The case requires three `<redacted>`, `FSBroker1234` kept, exit 0 and no leak. On the round-3 version the case fails.

### Non-blocking

1. Library names. Accepted: a library keeps its name only when the profile shows it was loaded from `/lib`, `/lib64`, `/usr/lib`, `/usr/lib64` or the browser's own folder, or when it is the vDSO. Otherwise its frames become `<redacted>`, and it is left out of the library list. Build IDs are printed only as hex. In the real raw profile all 137 libraries pass this check (113 from `/lib/x86_64-linux-gnu`, 17 from the browser folder, 5 from `/usr/lib/x86_64-linux-gnu`, the loader and the vDSO). The fixture adds a library from a home folder with a frame (redacted), one from `/tmp` named `libxul-PrivateClinic.so` (not listed), and a system library with a non-hex build ID (printed as `?`).
2. `main_status()` write errors: the function now reads the status into a variable and returns the status of the write, so a failed write stops the script. A thread that is gone still gives an empty snapshot.
3. Round 2 points 2, 4, 5, 6 and 7: kept as they are; the README calls the spin synthetic.
4. The gcc case: the symbolizer case now fails when gcc is installed but can't build the debug library, and says "gcc missing" only when there is no gcc.
5. Header wording: rewritten in short sentences ("It watches the browser's threads for about 5 seconds. Then Tor Browser's built-in profiler records for 10 seconds. ..."). It now says exactly what the filter keeps: library offsets, the file names and positions of the browser's own JavaScript, the fixed labels, and the thread names on the list.
6. "JavaScript locations in the browser's own files": the header, the README and the fact sheet now say "file names and positions", checked against the browser's own archives.
