### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53)

### Brief summary

dom0 keeps a qrexec connection to the clock qube open for every time request that the clock qube accepts but doesn't answer. It waits for the answer with no timeout, so the connections stay open after the calling qubes give up.

### Steps to reproduce

In dom0:

1. Create two qubes and start them:

   ```sh
   qvm-create --class AppVM --label red --prop netvm= clock
   qvm-create --class AppVM --label red --prop netvm= caller
   qvm-start clock caller
   ```

2. Make the time service in `clock` hang, and make `clock` the clock qube:

   ```sh
   qvm-run -u root -p clock 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\nexec sleep 100000\n" > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetDate'
   qubes-prefs clockvm clock
   ```

3. In `caller`, start five time requests at once, each giving up after 60 s:

   ```sh
   qvm-run -p caller 'for i in 1 2 3 4 5; do (timeout 60 qrexec-client-vm @default qubes.GetDate; echo "exit=$?") & done; wait'
   ```

4. Count the connections from dom0 to `clock`, then again a minute later:

   ```sh
   pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   ```

Afterwards, run `qvm-kill clock caller`, set `clockvm` back to its earlier value and remove the two qubes.

### Expected behavior

dom0 doesn't keep a connection to `clock` for a request whose caller gave up a minute ago, so the second count in step 4 is `0`.

### Actual behavior

All five requests time out in `caller`, and dom0 still holds all five connections a minute later:

```
$ pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
$ sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
```

### Additional information

In dom0, the `qubes.GetDate` service passes each request to a running clock qube and waits for the answer with no timeout ([source](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc/qubes.GetDate#L42-L50)). QubesOS/qubes-core-admin#1016 adds a timeout.

Each waiting connection also holds 33 of the 1024 grant pages that dom0 has by default (figures from QubesOS/qubes-core-admin-linux#253, which raises the limit). So about 31 waiting requests would fill the pool, or fewer when many qubes are running. New qubes and new calls from dom0 to qubes would then fail. I didn't test running out of grant pages.

<details><summary>Log of my run of the steps</summary>

```
# 2026-12-15T13:59:15Z QubesOS/qubes-issues#11373: steps run as written, as the dom0 user
# Qubes release 4.3.2 (R4.3); qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 ; xen 4.19.6; default template fedora-44-xfce
# clock qube before the steps: sys-net; running qubes: dom0 sys-firewall sys-net sys-usb 
# 1. Create two qubes and start them
$ qvm-create --class AppVM --label red --prop netvm= clock
$ qvm-create --class AppVM --label red --prop netvm= caller
# test system setup, not part of the steps: qvm-prefs clock qrexec_timeout 1800; qvm-prefs caller qrexec_timeout 1800
$ qvm-start clock caller
# 2. Make the time service in clock hang, and make clock the clock qube
$ qvm-run -u root -p clock 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\nexec sleep 100000\n" > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetDate'
$ qubes-prefs clockvm clock
# 3. In caller, start five time requests at once, each giving up after 60 s
$ qvm-run -p caller 'for i in 1 2 3 4 5; do (timeout 60 qrexec-client-vm @default qubes.GetDate; echo "exit=$?") & done; wait'
exit=124
exit=124
exit=124
exit=124
exit=124
# 4. In dom0, count the connections from dom0 to clock, then again a minute later
$ pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
$ sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
5
# check, not part of the steps: $ ps -o etimes=,args= -C qrexec-client | grep -- '-d clock'
    120 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    120 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    120 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    119 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
    119 /usr/lib/qubes/qrexec-client -d clock DEFAULT:QUBESRPC qubes.GetDate+ dom0
# Afterwards: stop both qubes, set the clock qube back and remove them
$ qvm-kill clock caller
$ qubes-prefs clockvm sys-net
$ qvm-remove -f clock caller
# after the steps: clock qube sys-net; running qubes: dom0 sys-firewall sys-net sys-usb 
# 2026-12-15T14:03:30Z end
```

The log, the step file and the script that ran it are in [this folder](PROOF_URL).

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and unknown, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
