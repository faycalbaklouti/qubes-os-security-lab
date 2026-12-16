# Facts: QubesOS/qubes-issues#11373 (in-place edit of our open issue)

Template: Bug report (Markdown template), the six headings exactly. Kind and priority stay `[bug:mid]`. No security-grounds paragraph (bug).
New title (no exhaustion claim, which was never run): Time requests that the clock qube never answers leave processes running in dom0 [bug:mid]

## What the user sees
- dom0 keeps waiting for the clock qube after the calling qube gives up. When the clock qube accepts a time request (`qubes.GetDate`) and never answers, dom0 keeps one `qrexec-client` process per request, with no timeout.
- Who: anyone whose clock qube stops answering time requests while qubes keep asking (qubes ask for the time, for example after resume).

## Steps (run exactly as written on stock Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53, 15 Dec 2026; log on the proof page)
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
4. Count the connections from dom0 to `clock`, then again a minute later:
   ```sh
   pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
   ```
Afterwards: `qvm-kill clock caller`, set `clockvm` back to the value from step 2, `qvm-remove -f clock caller`.

## Expected / Actual (observations)
- Expected: the second count in step 4 is `0` (dom0 stops waiting once nobody is waiting for the answer, or after a timeout).
- Actual: all five requests in `caller` print `exit=124` (the 60 s timeout); five `qrexec-client` processes are still running in dom0 a minute later; both counts are 5:
  ```
  $ pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
  5
  $ sleep 60; pgrep -fc 'qrexec-client .*-d clock .*qubes.GetDate'
  5
  ```
  A check after the steps (`ps -o etimes=,args= -C qrexec-client`) showed the five processes 119 or 120 s old.

## Cause (one permalink)
- dom0's `qubes.GetDate` passes each request to a running clock qube and waits for its answer with no timeout: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes-rpc/qubes.GetDate#L42-L50 (v4.3.53).

## Consequence, not tested (one sentence, no arithmetic)
- Each such process also holds dom0 grant pages. QubesOS/qubes-core-admin-linux#253 gives the figures and raises dom0's limit; it is related work, not the fix. Running out of grant pages was not tested.

## Fix
- Our open PR QubesOS/qubes-core-admin#1016 adds a timeout to that wait (say only "adds a timeout"; the PR may still change). Neither PR has shipped.

## Releases
- R4.3 (`qubes-core-dom0` 4.3.53).

## Proof
- PROOF_URL (folder proofs/QubesOS__qubes-issues__11373-steps: steps, runner script and the run log, published by the judge).

## Fold (one; D3.7 live result): the timeout and process-age lines, verbatim from the run log (the two counts stay visible under Actual, not in the fold)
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

## Notes for the writer
- Our PRs are open, so the issue stays short and points to them.
- Release line: R4.3 (`qubes-core-dom0` 4.3.53)
- The fold's summary should say it is the log of a run of these steps; a link to PROOF_URL after it.
- No mentions, no lab or host names.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
