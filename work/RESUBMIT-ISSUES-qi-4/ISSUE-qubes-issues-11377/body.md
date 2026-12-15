### Qubes OS release

R4.3 (tested on 4.3.2 with `qubes-core-qrexec-dom0` 4.3.15-1)

### Brief summary

A qube loses qrexec when it calls a service whose name and argument together are longer than about 4 KiB. The call is refused, and the `qrexec-daemon` for that qube exits in dom0. After that, `qvm-run` to the qube fails until the qube is restarted.

### Steps to reproduce

In dom0:

1. Create two qubes and start them:

   ```sh
   qvm-create --class AppVM --label red caller
   qvm-create --class AppVM --label red target
   qvm-start caller target
   ```

2. Add a test service to `target` and allow `caller` to call it:

   ```sh
   qvm-run -u root -p target 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT}\n" > /usr/local/etc/qubes-rpc/test.Count && chmod 755 /usr/local/etc/qubes-rpc/test.Count'
   echo 'test.Count * caller target allow' | sudo tee /etc/qubes/policy.d/30-test.policy
   ```

3. Call the service from `caller`, first with a short argument, then with 4500 bytes:

   ```sh
   qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
   qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
   ```

4. Run a command in `caller` again:

   ```sh
   qvm-run -p caller 'echo ok'
   ```

Afterwards, remove the policy file and the two qubes.

### Expected behavior

The second call in step 3 prints `arglen=4500` and `exit=0`. Step 4 prints `ok`.

### Actual behavior

The short call works. The long call is refused, and step 4 fails because the daemon for `caller` is gone. Steps 3 and 4 printed this in my run:

```
$ qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
arglen=5
exit=0
$ qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
exit=126
Request refused
$ qvm-run -p caller 'echo ok'
2026-12-14 21:52:02.130 qrexec-client[17212]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.caller: No such file or directory
```

In dom0, `/var/log/qubes/qrexec.caller.log` ends with this line:

```
2026-12-14 21:52:01.921 qrexec-daemon[16764]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
```

After I restarted `caller`, step 4 printed `ok` again.

### Additional information

The control vchan between a qube and its daemon has [4096-byte rings](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/agent/qrexec-agent.c#L411). The daemon reads a whole service request with [one `libvchan_recv()` call](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1545-L1555) and exits when that call fails. Version 4.3.15 already includes QubesOS/qubes-core-qrexec#244, which makes the agent send such a request in pieces, but the daemon still reads it all at once. The agent reads commands from dom0 [the same way](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/agent/qrexec-agent.c#L603-L607). I didn't test that direction. QubesOS/qubes-core-qrexec#261 makes both sides transfer such payloads in chunks. The log below and the rest of my run are in [this folder](PROOF_URL).

<details><summary>Log of my run of the steps</summary>

```
# 2026-12-14T21:48:42Z QubesOS/qubes-issues#11377: steps run as written, as the dom0 user
# Qubes release 4.3.2 (R4.3); qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch ; xen 4.19.6; dom0 kernel 6.18.64-1.qubes.fc41.x86_64
# 1. Create two qubes and start them
$ qvm-create --class AppVM --label red caller
$ qvm-create --class AppVM --label red target
# test system setup, not part of the steps: qvm-prefs caller qrexec_timeout 1800; qvm-prefs target qrexec_timeout 1800
$ qvm-start caller target
# 2. Add a test service to target and allow caller to call it
$ qvm-run -u root -p target 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT}\n" > /usr/local/etc/qubes-rpc/test.Count && chmod 755 /usr/local/etc/qubes-rpc/test.Count'
$ echo 'test.Count * caller target allow' | sudo tee /etc/qubes/policy.d/30-test.policy
test.Count * caller target allow
# 3. Call the service from caller, first with a short argument, then with 4500 bytes
$ qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
arglen=5
exit=0
$ qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
exit=126
Request refused
# 4. Run a command in caller again
$ qvm-run -p caller 'echo ok'
2026-12-14 21:52:02.130 qrexec-client[17212]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.caller: No such file or directory
[exit status 125]
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and unknown, text by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Neon.

Written with AI assistance.
