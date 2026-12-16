### Qubes OS release

R4.3 (`qubes-core-qrexec` 4.3.15: dom0 `qubes-core-qrexec-dom0-4.3.15-1.fc41`, qubes `qubes-core-qrexec-vm-4.3.15-1.fc44`)

### Brief summary

A qube calls a qrexec service, and the service name plus argument is longer than about 4 KiB. The call is refused, and the qube's qrexec-daemon in dom0 exits. After that, dom0 can't reach the qube over qrexec until the qube is restarted. Calls with short arguments work.

### Steps to reproduce

All commands run in a dom0 terminal.

1. Create two qubes and start them:
   ```
   qvm-create --class AppVM --label red caller
   qvm-create --class AppVM --label red target
   qvm-start caller target
   ```
2. Add a test service to target and allow caller to call it:
   ```
   qvm-run -u root -p target 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT}\n" > /usr/local/etc/qubes-rpc/test.Count && chmod 755 /usr/local/etc/qubes-rpc/test.Count'
   echo 'test.Count * caller target allow' | sudo tee /etc/qubes/policy.d/30-test.policy
   ```
3. Call the service from caller, first with a short argument, then with a 4500-byte one:
   ```
   qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
   qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
   ```
4. Run a command in caller again:
   ```
   qvm-run -p caller 'echo ok'
   ```

### Expected behavior

Step 4 prints `ok`, so caller still has working qrexec whatever happens to the long call.

### Actual behavior

The long call is refused, caller's qrexec-daemon exits, and step 4 fails with `connect /var/run/qubes/qrexec.caller: No such file or directory`.

### Additional information

**Cause:** I think this is the daemon reading the whole service request with one `libvchan_recv()` and exiting when that read fails. The read fails for any request larger than the 4 KiB control vchan ring: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1545-L1556

**Fix:** QubesOS/qubes-core-qrexec#261 sends and receives control messages in chunks across the ring. Its proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md

**Scope:** It fails only when the qube starts the call. Commands longer than 4 KiB sent from dom0 to a qube (5 KB to 60 KB) worked in my tests.

**Workaround:** Restart the qube with `qvm-shutdown --wait caller; qvm-start caller`. After the restart, `qvm-run -p caller 'echo ok'` prints `ok`.

<details><summary>Decisive lines of the run on Qubes OS 4.3.2</summary>

```
# step 3, short argument
arglen=5
exit=0
# step 3, 4500-byte argument
Request refused
exit=126
# step 4 (exit status 125)
qrexec-client[17212]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.caller: No such file or directory
# end of /var/log/qubes/qrexec.caller.log
qrexec-daemon[16764]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
```

After this, no qrexec-daemon process is left for caller.

</details>

Proof (steps.txt, run.log, after.log): PROOF_URL

Written with AI assistance: an AI agent ran the steps on a Qubes OS 4.3.2 test system and wrote this text; no person checked them by hand.
