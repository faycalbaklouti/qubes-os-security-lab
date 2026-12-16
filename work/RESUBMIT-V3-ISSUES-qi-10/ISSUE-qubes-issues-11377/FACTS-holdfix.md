# Facts for QubesOS/qubes-issues#11377 (body rewrite)

Title (new, kind and priority unchanged): A qube loses qrexec after a call with a long service argument [bug:low]

- What the user sees: a qube calls a qrexec service whose name plus argument is longer than about 4 KiB. The call is refused, and that qube's qrexec-daemon in dom0 exits. After that dom0 can't reach the qube over qrexec (`qvm-run` fails) until the qube is restarted.
- Who hits it and when: any qube that makes such a call, for example `qrexec-client-vm` with a long argument. Short arguments work.
- Release: R4.3, `qubes-core-qrexec` 4.3.15 (dom0 `qubes-core-qrexec-dom0-4.3.15-1.fc41`, qubes `qubes-core-qrexec-vm-4.3.15-1.fc44`).
- Steps (all commands in a dom0 terminal; run exactly as written, with no setup line, on 16 Dec 2026 on bare-metal Qubes OS 4.3.2 with KSM off):
  1. Create two qubes and start them: `qvm-create --class AppVM --label red caller`, `qvm-create --class AppVM --label red target`, `qvm-start caller target`
  2. Add a test service to target and allow caller to call it:
```
qvm-run -u root -p target 'mkdir -p /usr/local/etc/qubes-rpc && printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT}\n" > /usr/local/etc/qubes-rpc/test.Count && chmod 755 /usr/local/etc/qubes-rpc/test.Count'
echo 'test.Count * caller target allow' | sudo tee /etc/qubes/policy.d/30-test.policy
```
  3. Call the service from caller, first with a short argument, then with 4500 bytes:
```
qvm-run -p caller 'qrexec-client-vm target test.Count+short; echo exit=$?'
qvm-run -p caller 'qrexec-client-vm target test.Count+$(head -c 4500 /dev/zero | tr "\0" a); echo exit=$?'
```
  4. Run a command in caller again: `qvm-run -p caller 'echo ok'`
- Expected: step 4 prints `ok`: whatever happens to the long call, caller keeps working qrexec. (With the fix PR the 4500-byte call is also delivered; that is on the PR's proof page, not a design requirement.)
- Actual, decisive lines of the 16 Dec run: the short call prints `arglen=5` and `exit=0`; the long call prints `Request refused` and `exit=126`; step 4 prints `2026-12-16 07:22:49.348 qrexec-client[3701051]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.caller: No such file or directory` (exit status 125). The last line of caller's daemon log (`/var/log/qubes/qrexec.caller.log`) is `2026-12-16 07:22:49.229 qrexec-daemon[3700791]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting`, and the socket `/var/run/qubes/qrexec.caller` is gone. Do NOT say that no qrexec-daemon process is left: two forked qrexec-daemon processes for caller (parent PID 1) were still listed, they just don't serve the socket; leave that detail on the proof page.
- Cause pointer (one permalink): the daemon reads the whole service request with one `libvchan_recv()` and exits when it fails, which it does for a request larger than the 4 KiB control vchan ring: https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L1545-L1556 (tag v4.3.15)
- Limitation: the failure occurs when a qube initiates the call. Commands sent from dom0 to a qube that were longer than 4 KiB worked in the tests on 4.3.15 (5 KB to 60 KB, bare-metal Qubes OS 4.3.2, on the fix PR's proof page).
- Workaround: restart the qube (`qvm-shutdown --wait caller; qvm-start caller`, then `qvm-run -p caller 'echo ok'` prints `ok`; in the proof's checks.log).
- Fix: QubesOS/qubes-core-qrexec#261 (open). It sends and receives control messages in chunks across the ring. Its proof page (bare-metal Qubes OS 4.3.2): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md
- Proof page for the steps run (steps.txt, run.log, checks.log): PROOF_URL (write this placeholder exactly; the publisher replaces it).
- Dropped on purpose: container ASan/UBSan harness numbers, socket tests and fuzz runs (they belong to the PR), the old claim that qrexec-agent fails too.
- Disclosure sentence facts: an AI agent ran the steps on a Qubes OS 4.3.2 test system and wrote this text; no person checked them by hand.

Placement (council round 1): Actual keeps the observed result visible in plain words (one short code block at most). Put the decisive trace lines in exactly one <details><summary>...</summary> fold under Additional information, then the proof link. No fold anywhere else.

Format: QubesOS/qubes-issues, an edit in place of our own open issue (filed with the Minor bug report template). Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Our fix PR is open, so the issue stays short and points to it; the PR carries the explanation. Brief summary: what the user sees, who hits it and when, in one to three sentences, the first with no file, function or variable name. Expected and Actual are observations. Additional information points (cause, fix link, workaround, affected releases, proof), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names. This is a bug, not a security issue: no security-grounds paragraph and no security claim. The body ends with exactly one line: `Written with AI assistance: <what the AI did and what was checked by hand>.`
