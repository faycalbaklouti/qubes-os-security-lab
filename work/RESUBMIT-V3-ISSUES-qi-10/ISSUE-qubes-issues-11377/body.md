### Qubes OS release

R4.3 (`qubes-core-qrexec` 4.3.15: dom0 `qubes-core-qrexec-dom0-4.3.15-1.fc41`, qubes `qubes-core-qrexec-vm-4.3.15-1.fc44`)

### Brief summary

A qube's qrexec call is refused if the service name plus argument exceeds about 4 KiB, and its qrexec-daemon in dom0 exits. dom0 can't reach the qube over qrexec until the qube restarts.

### Steps to reproduce

In dom0:

1. Create and start two qubes:
   ```
   qvm-create --class AppVM --label red caller
   qvm-create --class AppVM --label red target
   qvm-start caller target
   ```
2. Add a test service to target and grant caller access:
   ```
   qvm-run -u root -p target 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT}\n" > /usr/local/etc/qubes-rpc/test.Count && chmod 755 /usr/local/etc/qubes-rpc/test.Count'
   echo 'test.Count * caller target allow' | sudo tee /etc/qubes/policy.d/30-test.policy
   ```
3. From caller, try a short argument, then 4500 bytes:
   ```
   qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
   qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
   ```
4. Run a command in caller again:
   ```
   qvm-run -p caller 'echo ok'
   ```

### Expected behavior

Step 4 prints `ok` regardless of the long call's outcome.

### Actual behavior

The long call is refused, caller's qrexec-daemon exits, and step 4 reports a missing socket.

### Additional information

Cause: The daemon reads the whole request with one `libvchan_recv()`. For requests larger than the 4 KiB control vchan ring, the read fails and the daemon exits: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1545-L1556

Fix: QubesOS/qubes-core-qrexec#261 sends and receives control messages in chunks across the ring. Its proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md

Scope: In tests, 5 KB to 60 KB commands from dom0 to a qube worked.

Workaround: `qvm-shutdown --wait caller; qvm-start caller`. Step 4 then prints `ok`.

<details><summary>Decisive lines of the run on Qubes OS 4.3.2</summary>

```
# step 3, short argument
arglen=5
exit=0
# step 3, 4500-byte argument
Request refused
exit=126
# step 4 (exit status 125)
2026-12-16 07:22:49.348 qrexec-client[3701051]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.caller: No such file or directory
# end of /var/log/qubes/qrexec.caller.log
2026-12-16 07:22:49.229 qrexec-daemon[3700791]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
```

</details>

Proof (steps.txt, run.log, checks.log): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-issues__11377-steps/README.md

Written with AI assistance: an AI agent ran the steps on a Qubes OS 4.3.2 test system and wrote this text, and no person checked them by hand.
