### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53)

### Brief summary

If the clock qube accepts a time request but never answers, dom0 keeps waiting after the caller gives up, with no timeout. Each such request leaves one `qrexec-client` process in dom0. Processes accumulate with repeated requests, for example after resume.

### Steps to reproduce

In dom0:

1. Create two qubes and start them:
   ```sh
   qvm-create --class AppVM --label red --prop netvm= clock
   qvm-create --class AppVM --label red --prop netvm= caller
   qvm-start clock caller
   ```
2. Record `qubes-prefs clockvm`, make the time service in `clock` hang, then set it as the clock qube:
   ```sh
   qvm-run -u root -p clock 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\nexec sleep 100000\n" > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetDate'
   qubes-prefs clockvm clock
   ```
3. In `caller`, start five concurrent time requests with a 60 s timeout each:
   ```sh
   qvm-run -p caller 'for i in 1 2 3 4 5; do (timeout 60 qrexec-client-vm @default qubes.GetDate; echo "exit=$?") & done; wait'
   ```
4. Count the matching `qrexec-client` processes in dom0 twice, a minute apart:
   ```sh
   pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   ```

To clean up, run `qvm-kill clock caller`, set `clockvm` back to the value from step 2, then run `qvm-remove -f clock caller`.

### Expected behavior

dom0 stops waiting when the caller gives up or the request times out, so the second count is `0`.

### Actual behavior

All five requests time out (`exit=124`), but both counts are 5:
```
$ pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
$ sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
```

### Additional information

dom0's `qubes.GetDate` forwards each request to the running clock qube and waits without a timeout:
https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc/qubes.GetDate#L42-L50

Each process holds dom0 grant pages. I didn't test exhaustion. QubesOS/qubes-core-admin-linux#253 gives the figures and raises dom0's limit but does not fix the wait.

QubesOS/qubes-core-admin#1016 adds a timeout to that wait.

<details><summary>Qubes OS 4.3.2 run: timeouts and process ages</summary>

```
$ qvm-run -p caller 'for i in 1 2 3 4 5; do (timeout 60 qrexec-client-vm @default qubes.GetDate; echo "exit=$?") & done; wait'
exit=124
exit=124
exit=124
exit=124
exit=124
# check, not part of the steps: $ ps -o etimes=,args= -C qrexec-client | grep -- '-d clock'
    120 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    120 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    120 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    119 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    119 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
```

</details>

Steps, runner script and full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-issues__11373-steps/README.md

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
