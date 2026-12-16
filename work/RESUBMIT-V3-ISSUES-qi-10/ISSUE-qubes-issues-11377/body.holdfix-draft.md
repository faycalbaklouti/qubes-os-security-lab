### Qubes OS release

R4.3 (`qubes-core-qrexec` 4.3.15)

### Brief summary

If a qube calls a qrexec service and the service name plus argument is longer than about 4 KiB, the call is refused and dom0 loses qrexec to that qube. After that, `qvm-run` to the qube fails until the qube is restarted. Calls with short arguments work.

### Steps to reproduce

Run all commands in a dom0 terminal.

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
3. Call the service from caller twice, first with a short argument and then with a 4500-byte one:
```
qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
```
4. Run a command in caller again: `qvm-run -p caller 'echo ok'`

### Expected behavior

Step 4 prints `ok`, whatever happened to the long call.

### Actual behavior

The long call prints `Request refused` (exit 126), and step 4 fails with `connect /var/run/qubes/qrexec.caller: No such file or directory` (exit status 125).

### Additional information

- Cause: caller's qrexec-daemon in dom0 reads the whole service request with a single `libvchan_recv()` and exits if that fails. It fails when the request is larger than the 4 KiB control vchan ring: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1545-L1556 (v4.3.15)
- Only calls that a qube starts are affected. Commands longer than 4 KiB sent from dom0 to a qube (5 KB to 60 KB) worked in my tests.
- Workaround: restart the qube with `qvm-shutdown --wait caller; qvm-start caller`. After that, `qvm-run -p caller 'echo ok'` prints `ok`.
- Fix: QubesOS/qubes-core-qrexec#261 sends and receives control messages in chunks across the ring. Its proof page is here: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md
- Tested on bare-metal Qubes OS 4.3.2 with `qubes-core-qrexec-dom0-4.3.15-1.fc41` in dom0 and `qubes-core-qrexec-vm-4.3.15-1.fc44` in the qubes.

<details><summary>Decisive lines from the run</summary>

Short call:
```
arglen=5
exit=0
```
Long call:
```
Request refused
exit=126
```
Step 4:
```
2026-12-16 07:22:49.348 qrexec-client[3701051]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.caller: No such file or directory
```
Last line of `/var/log/qubes/qrexec.caller.log`:
```
2026-12-16 07:22:49.229 qrexec-daemon[3700791]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
```
</details>

Full steps and logs: PROOF_URL

Written with AI assistance: an AI agent ran the steps on a Qubes OS 4.3.2 test system and wrote this text; no person checked the steps by hand.
