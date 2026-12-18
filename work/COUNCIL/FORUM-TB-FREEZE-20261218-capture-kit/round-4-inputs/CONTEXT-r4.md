# Capture kit, round 4 (needs GRANT-ROUND-4 from the orchestrator): what changed since round 3

Round 3 (GPT 6.3 Astra) had 3 blocking points; round-3/RESPONSES.md answers each (copied below). The council allows 3 rounds, so this round runs only if the orchestrator writes GRANT-ROUND-4 in the item's folder. This round reviews the final files: tb-freeze-capture.sh, tbf_symbolize.py (unchanged since round 3) and kit_test.py. since-round-3.diff is the change in this round; capture-kit.diff is the change against the version the verifier reviewed. kit-test-output.txt is the full harness run on this exact version; kit-test-on-previous-version.txt runs the three new cases on the round-3 version, where they fail. live/ has the healthy and synthetic-spin runs of this exact version on bare-metal Qubes OS 4.3.2; thread-names-15s.txt and thread-names-60s.txt are the source of the thread-name list.

## What changed in the code

- JavaScript frames keep only the file name (never the folders) and the position, and only when the file name is one of the files in Tor Browser's omni.ja archives; self-hosted and [System Principal] stay as exact names. A "?" or "#" anywhere in the frame name drops the position.
- save() records the phase right after the signal and reads /proc/uptime in the shell itself (now_cs, no subshell); the window in remove_profile() reads the clock the same way.
- Thread snapshots hold only thread ID, state, user and system time. The report reads the name of each printed thread from /proc as bytes and prints it only when, with digits removed, it is one of 55 names collected from the parent process of a healthy Tor Browser 16.0.4; otherwise <redacted>, or (exited).
- Libraries keep their names only when the profile's path is under /lib, /lib64, /usr/lib, /usr/lib64 or the browser's folder, or for the vDSO; otherwise their frames become <redacted> and they are left out of the library list. Build IDs are printed only when they are hex. All 137 libraries of the real raw profile pass.
- main_status() returns the status of its write.
- Harness: new cases odd-thread-names and int-to-group-at-clock-read; fixture with the round-3 path examples, libraries from a home folder and /tmp, and a non-hex build ID; a gcc that fails is a failure.
