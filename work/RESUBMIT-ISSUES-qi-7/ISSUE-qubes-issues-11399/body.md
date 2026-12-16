### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`)

### Brief summary

A qrexec call from a qube gets no answer if a signal kills its policy handler before the call is allowed or refused. The policy handler is the process that qrexec-daemon in dom0 forks to get the policy decision.

### Steps to reproduce

All commands run in dom0, with throwaway qubes.

1. Create a caller, a target and a third app qube, and start the caller:
   ```
   qvm-create --class AppVM --label red --prop netvm= test-caller
   qvm-create --class AppVM --label red --prop netvm= test-target
   qvm-create --class AppVM --label red --prop netvm= test-gui
   qvm-start test-caller
   ```
2. Give the third qube a `policy.Ask` service that only sleeps, and make that qube the caller's `guivm`. Calls that match an `ask` rule then wait without a prompt:
   ```
   printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io test-gui 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'
   qvm-prefs test-caller guivm test-gui
   ```
3. Add the rule `test.Ask * test-caller test-target ask` to `/etc/qubes/policy.d/25-test.policy`.
4. Wait 30 seconds, then start a call in the background:
   ```
   qvm-run --pass-io test-caller 'timeout 60 qrexec-client-vm test-target test.Ask </dev/null; echo exit=$?' &
   ```
5. Five seconds later, list the children of the caller's qrexec-daemon:
   ```
   d=$(pgrep -o -f '^/usr/sbin/qrexec-daemon .* test-caller ')
   ps -o pid=,etimes=,args= --ppid "$d"
   ```
6. If the list has one line, kill that process, with the PID from its first column:
   ```
   sudo kill -9 <PID>
   ```
7. After the call returns, check that the caller can still call `qubes.GetDate`:
   ```
   qvm-run --pass-io test-caller 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
   ```

Step 2 stands in for a confirmation prompt that nobody answers. I didn't test with a real prompt.

### Expected behavior

The call from step 4 fails with `Request refused` right after the kill.

### Actual behavior

Five seconds after the call started, the daemon had one child, 2 seconds old. One second after the kill the daemon had no child. The call from step 4 still waited until its 60-second `timeout` ended it. The caller's qrexec log got no line about the killed process. The call from step 7 worked. An excerpt from my run, with the qube renamed:

```
$ ps -o pid=,etimes=,args= --ppid "$d"
 500688       2 /usr/sbin/qrexec-daemon -q -u 9cf6546a-b4d8-485f-bc15-0f5252597913 -- 263 test-caller user
$ sudo kill -9 500688
(process 500688 alive one second after the kill: no; children of the daemon: 0)
(the call of step 4 returned 63 s after it started and printed:)
exit=124
```

### Additional information

The daemon refuses a pending call when its policy handler exits with an error code. But the daemon skips a handler that a signal killed. So it neither refuses that call nor frees the slot that the call holds in `policy_pending`: [`reap_children()`](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L822-L843) in 4.3.15.

I filed this as a reliability bug, not a security issue: the test needs a kill in dom0, and it shows a call that waits.

Fix: QubesOS/qubes-core-qrexec#256. It also covers #11331.

Script and raw log of the run below: [proofs/QubesOS__qubes-issues__11399](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a47541b93e5144e60b5d47cbf6f6fe56b1463b0a/proofs/QubesOS__qubes-issues__11399).

<details><summary>The whole run on a stock R4.3.2 dom0 (qubes and the policy file renamed; one line about a kernel memory setting of the test machine left out)</summary>

```
== 2026-12-15T13:54:55Z host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
Qubes release 4.3.2 (R4.3)
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
rpm -V qubes-core-qrexec-dom0: clean
default rules for the call of step 7:
qubes.GetDate           *           @tag:anon-vm    @anyvm      deny
qubes.GetDate           *           @anyvm          @anyvm      allow target=dom0
== step 1: three app qubes, the caller started
$ qvm-create --class AppVM --label red --prop netvm= test-caller
$ qvm-create --class AppVM --label red --prop netvm= test-target
$ qvm-create --class AppVM --label red --prop netvm= test-gui
$ qvm-start test-caller
== step 2: the caller's ask calls stay pending, because its guivm is a qube whose policy.Ask service only sleeps
$ printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io test-gui 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'
$ qvm-prefs test-caller guivm test-gui
== step 3: the ask rule
$ echo 'test.Ask * test-caller test-target ask' > /etc/qubes/policy.d/25-test.policy
(qubes-policy-lint: ok)
== step 4: wait 30 seconds, then start the call in the background
(the caller's qrexec-daemon: pid 499340; its children right before the call: 0)
$ qvm-run --pass-io test-caller 'timeout 60 qrexec-client-vm test-target test.Ask </dev/null; echo exit=$?' &
== step 5, five seconds later: list the children of the caller's qrexec-daemon (pid, seconds alive, command)
$ d=$(pgrep -o -f '^/usr/sbin/qrexec-daemon .* test-caller ')
$ ps -o pid=,etimes=,args= --ppid "$d"
 500688       2 /usr/sbin/qrexec-daemon -q -u 9cf6546a-b4d8-485f-bc15-0f5252597913 -- 263 test-caller user
== step 6: the list has one line, so kill that process
$ sudo kill -9 500688
(process 500688 alive one second after the kill: no; children of the daemon: 0)
(the call of step 4 returned 63 s after it started and printed:)
exit=124
== step 7: another call from the same qube
$ qvm-run --pass-io test-caller 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
2026-12-15T14:00:02+00:00
exit=0
== the daemon's log /var/log/qubes/qrexec.test-caller.log since step 4
(lines added: 30; of these from the notification proxy, which finds no notification daemon on a dom0 without a desktop session: 30)
(the other added lines:)
(end of the other added lines)
== decisions of the policy daemon for the caller since step 4
  Dec 15 13:59:00 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:02 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:03 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:06 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:09 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:13 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:18 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:26 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:37 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 13:59:53 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.Notifications+: test-caller -> @default: allowed to dom0
  Dec 15 14:00:02 dom0 qrexec-policy-daemon[2449]: qrexec: qubes.GetDate+: test-caller -> @default: allowed to dom0
(end of decisions)
== done 2026-12-15T14:00:02Z
== cleanup: 0 test qubes left; policy file removed; rpm -V qubes-core-qrexec-dom0: clean
```

</details>

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
