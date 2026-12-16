# Facts: QubesOS/qubes-issues#11399 (in-place edit of our open issue)

Kind and priority: bug:low. Template: Minor bug report, the six headings exactly.
Title (new): A qrexec call gets no answer if its policy handler is killed by a signal [bug:low]
Qubes OS release line: R4.3 (qubes-core-qrexec-dom0 4.3.15-1)
- Timing wording: the call ran under `timeout 60`; it got no answer, and the timeout ended it (it returned 63 s after the start, exit=124). Never say "forever" or "hangs".

- What the user sees: a qrexec call from a qube gets no answer if a signal kills its policy handler before the call is allowed or refused. The caller waits until something else ends it. The policy handler is the process that the qube's qrexec-daemon in dom0 forks to get the policy decision.
- Who hits it: a call whose policy handler is killed, for example by the OOM killer or `kill -9` in dom0, while the decision is pending (for example while an ask prompt is open). Later calls from the same qube still work.
- Steps (all in dom0, throwaway qubes; run as written on 15 Dec on a stock Qubes OS 4.3.2 dom0 in a test install):
  1. Create a caller, a target and a third app qube, and start the caller:
     qvm-create --class AppVM --label red --prop netvm= test-caller
     qvm-create --class AppVM --label red --prop netvm= test-target
     qvm-create --class AppVM --label red --prop netvm= test-gui
     qvm-start test-caller
  2. Give the third qube a `policy.Ask` service that only sleeps, and make it the caller's `guivm`, so calls that match an `ask` rule wait without a prompt:
     printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io test-gui 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'
     qvm-prefs test-caller guivm test-gui
  3. Add the rule: echo 'test.Ask * test-caller test-target ask' > /etc/qubes/policy.d/25-test.policy
  4. Wait 30 seconds, then start a call in the background:
     qvm-run --pass-io test-caller 'timeout 60 qrexec-client-vm test-target test.Ask </dev/null; echo exit=$?' &
  5. Five seconds later, list the children of the caller's qrexec-daemon:
     d=$(pgrep -o -f '^/usr/sbin/qrexec-daemon .* test-caller ')
     ps -o pid=,etimes=,args= --ppid "$d"
  6. Kill the one process listed: sudo kill -9 <PID>
- Expected: the call from step 4 fails with `Request refused` right after the kill.
- Actual (observed, exact lines, qube renamed):
  $ ps -o pid=,etimes=,args= --ppid "$d"
   500688       2 /usr/sbin/qrexec-daemon -q -u 9cf6546a-b4d8-485f-bc15-0f5252597913 -- 263 test-caller user
  $ sudo kill -9 500688
  (process 500688 alive one second after the kill: no; children of the daemon: 0)
  (the call of step 4 returned 63 s after it started and printed:)
  exit=124
  So the call waited until its 60-second `timeout` ended it. The caller's qrexec log got no line about the killed process. A `qubes.GetDate` call from the same qube afterwards worked (exit=0).
- Cause (the slot is named only here): the daemon refuses a pending call when its policy handler exits with an error, but skips a handler that a signal killed, so it neither refuses the call nor frees its slot: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L822-L843 (4.3.15; the same on main af10573).
- Limitation: step 2 stands in for a confirmation prompt that nobody answers; a real prompt wasn't tested.
- Fix: our open PR QubesOS/qubes-core-qrexec#256. It also covers #11331.
- Workaround: none.
- Proof page (script and raw log of exactly these steps): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a47541b93e5144e60b5d47cbf6f6fe56b1463b0a/proofs/QubesOS__qubes-issues__11399/README.md
- Layout (council round 1): the six template headings only. Actual behavior: the observed result in one or two sentences, with at most one verbatim error line. Additional information: cause pointer, fix link, the one limitation, the proof link, then exactly one plain `<details><summary>...</summary>` fold with the command and the decisive output lines listed under Actual above; no bold summary, no other fold. Use `qube`, never `VM`. Write cross-repository links as owner/repo#N.
- No security-grounds paragraph.
- Disclosure sentence (exact, last line): Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.
