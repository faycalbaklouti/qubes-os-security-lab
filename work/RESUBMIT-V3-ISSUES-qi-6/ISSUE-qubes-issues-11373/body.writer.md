Title: Time requests that the clock qube never answers leave processes running in dom0 [bug:mid]

### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53)

### Brief summary

If the clock qube accepts a time request (`qubes.GetDate`) but never answers, dom0 keeps waiting after the calling qube has given up. Each of these requests leaves one `qrexec-client` process running in dom0, and nothing times it out. This affects anyone whose clock qube stops answering while other qubes keep asking for the time, for example after resume.

### Steps to reproduce

In dom0:

1. Create two qubes and start them:
   ```sh
   qvm-create --class AppVM --label red --prop netvm= clock
   qvm-create --class AppVM --label red --prop netvm= caller
   qvm-start clock caller
   ```
2. Note the current value of `qubes-prefs clockvm`. Then make the time service in `clock` hang, and make `clock` the clock qube:
   ```sh
   qvm-run -u root -p clock 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\nexec sleep 100000\n" > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetDate'
   qubes-prefs clockvm clock
   ```
3. Start five time requests at once in `caller`, each giving up after 60 s:
   ```sh
   qvm-run -p caller 'for i in 1 2 3 4 5; do (timeout 60 qrexec-client-vm @default qubes.GetDate; echo "exit=$?") & done; wait'
   ```
4. Count the connections from dom0 to `clock`, then count again a minute later:
   ```sh
   pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   ```

To clean up, run `qvm-kill clock caller`, set `clockvm` back to the value from step 2, then run `qvm-remove -f clock caller`.

### Expected behavior

The second count in step 4 is `0`, because dom0 stops waiting once nobody wants the answer or after a timeout.

### Actual behavior

All five requests in `caller` time out (`exit=124`), but both counts in step 4 are 5:
```
$ pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
$ sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
```

### Additional information

dom0's `qubes.GetDate` hands each request to the running clock qube. It then waits for the answer with no timeout:
https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc/qubes.GetDate#L42-L50

Each of these processes also holds dom0 grant pages. I did not test running out of them. QubesOS/qubes-core-admin-linux#253 gives the figures and raises dom0's limit, but it is related work and does not fix this.

QubesOS/qubes-core-admin#1016 adds a timeout to that wait. Neither PR has shipped yet.

<details><summary>Log of a run of these steps on Qubes OS 4.3.2 (timeouts and process ages)</summary>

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

The steps, the runner script and the full log are here: PROOF_URL

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
