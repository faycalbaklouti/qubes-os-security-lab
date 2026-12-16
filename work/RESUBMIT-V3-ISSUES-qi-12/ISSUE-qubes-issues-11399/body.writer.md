Title: A qrexec call gets no answer if its policy handler is killed by a signal [bug:low]

### Qubes OS release

R4.3 (qubes-core-qrexec-dom0 4.3.15-1)

### Brief summary

A qrexec call from a qube gets no answer if a signal kills its policy handler before the call is allowed or refused. The caller waits until something else ends it. This happens when the OOM killer or a `kill -9` in dom0 hits the handler while the decision is pending, for example while an ask prompt is open. Later calls from the same qube still work.

### Steps to reproduce

All in dom0, with throwaway qubes.

1. Create a caller, a target and a third app qube, and start the caller:
```
qvm-create --class AppVM --label red --prop netvm= test-caller
qvm-create --class AppVM --label red --prop netvm= test-target
qvm-create --class AppVM --label red --prop netvm= test-gui
qvm-start test-caller
```
2. Give the third qube a `policy.Ask` service that only sleeps, and make it the caller's `guivm`, so calls that match an `ask` rule wait without a prompt:
```
printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io test-gui 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'
qvm-prefs test-caller guivm test-gui
```
3. Add the rule:
```
echo 'test.Ask * test-caller test-target ask' > /etc/qubes/policy.d/25-test.policy
```
4. Wait 30 seconds, then start a call in the background:
```
qvm-run --pass-io test-caller 'timeout 60 qrexec-client-vm test-target test.Ask </dev/null; echo exit=$?' &
```
5. Five seconds later, list the children of the caller's qrexec-daemon:
```
d=$(pgrep -o -f '^/usr/sbin/qrexec-daemon .* test-caller ')
ps -o pid=,etimes=,args= --ppid "$d"
```
6. Kill the one process listed: `sudo kill -9 <PID>`

### Expected behavior

The call from step 4 fails with `Request refused` right after the kill.

### Actual behavior

The call gets no answer and returns only when its 60-second `timeout` ends it, 63 s after it started, with `exit=124`. The caller's qrexec log has no line about the killed process, and a `qubes.GetDate` call from the same qube afterwards works.

### Additional information

I think the cause is that the daemon refuses a pending call when its policy handler exits with an error, but skips a handler that a signal killed, so it neither refuses the call nor frees its slot: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L822-L843 (4.3.15; the same on main). The fix is in QubesOS/qubes-core-qrexec#256, which also covers #11331. Step 2 stands in for a confirmation prompt that nobody answers; I didn't test a real prompt. The script and raw log of these steps: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a47541b93e5144e60b5d47cbf6f6fe56b1463b0a/proofs/QubesOS__qubes-issues__11399/README.md

<details><summary>Decisive lines from the run</summary>

```
$ ps -o pid=,etimes=,args= --ppid "$d"
 500688       2 /usr/sbin/qrexec-daemon -q -u 9cf6546a-b4d8-485f-bc15-0f5252597913 -- 263 test-caller user
$ sudo kill -9 500688
exit=124
```
</details>

Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.
