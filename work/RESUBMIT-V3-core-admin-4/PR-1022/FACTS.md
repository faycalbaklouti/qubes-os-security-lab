# Facts for the description of QubesOS/qubes-core-admin#1022

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026, after the shape round said `ship` for the final tree 6b71803c (two commits on main d6f47cb4: the fix, then its test; the same tree as the PR's earlier single commit). Sources: the final diff, the live run of 12 Dec (LIVE_URL below) and this lane's runs of CI's commands (PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (new: the fix commit's subject plus the tag): `api/admin: do not send features-request on admin.Events [bug:mid]`

Kind: `bug` (a dom0 service stops: availability only, no security claim).

## What breaks and why (V)

1. A qube can stop `qvm-start-daemon` in dom0 with one `qubes.FeaturesRequest` call. Qubes started afterwards get no GUI daemon.
2. Cause: `admin.Events` forwards the internal `features-request` event, and sends the features the qube requested as one field. That field can exceed the 64 KiB limit of the event listener in qubesadmin, which then exits with `LimitOverrunError`.
3. Change: the event is for qubesd extensions, so keep it out of `admin.Events`, next to `domain-is-fully-usable` in the same filter. qubesd's own extensions still get it.
4. Clients of `admin.Events` no longer see any `features-request` event. No code in qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager or qubes-gui-daemon listens for it.
5. Qubes OS 4.3 is affected: the fix commit cherry-picks onto release4.3 without a conflict.

## Testing and verification (T: these five short sentences, close to this wording; no semicolons)

6. The live test ran on Qubes OS 4.3.2 with the stock qubes-core-dom0 4.3.53 and with the same version rebuilt with this change, and a qube sent one features request with 24 values of 3000 bytes.
7. On the stock package `qvm-start-daemon` and a second `admin.Events` listener in dom0 exited with `LimitOverrunError`, and with the change both kept running.
8. With the change, qubesd's own features-request handler still ran, and a qube started afterwards got "Starting GUI" from `qvm-start-daemon`.
9. The new unit test fails without the fix and passes with it, also on the branch merged into current main, and CI's commands on main and on each commit gave the same failing tests as main.
10. That dom0 had no monitor, so `qvm-start-daemon` ran against a VNC display for the one test qube and the `qui-*` widgets weren't run, and the logs are on the [live test page](LIVE_URL) and the [commit checks page](PROOF_URL).

LIVE_URL is https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b9992e0f1a5119f676c7867eb9b2ed9a76ee214/proofs/QubesOS__qubes-core-admin__features-request-events/README.md (write it as this full URL). PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

11. Fold "Stock 4.3.53: the features request, then a qube restarted":

```text
### [stock] clients after normal use
qvm-start-daemon (115744): EXITED
admin.Events listener (115747): EXITED
[...]
### [stock] qvm-start-daemon log
[...]
asyncio.exceptions.LimitOverrunError: Separator is found, but chunk is longer than limit
```

12. Fold "With this change: the same request, then a qube restarted":

```text
### [core-fix] clients after normal use
qvm-start-daemon (116673): RUNNING
admin.Events listener (116676): RUNNING

### [core-fix] qvm-start-daemon log
test-qube: Starting GUI
```

13. Fold "Unit test test_278_events_skip_features_request":

```text
main's code with the final test:
1 failed, 303 deselected, 1 warning in 0.73s
the final tree:
1 passed, 303 deselected, 1 warning in 0.58s
the final tree with the fix commit reverted:
1 failed, 303 deselected, 1 warning in 0.54s
```

## Trailer (last lines, in this order)

14. No issue line (there is no qubes-issues ticket). Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The client-side reconnect change from the same live run (another repository, not part of this PR).
- "until the user logs in again" (not shown).
- Lab, host, lane and model names; that the test machine was nested; KSM.
