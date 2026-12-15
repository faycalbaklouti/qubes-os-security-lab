# qubesctl prints "No such domain" in place of the real start error (QubesOS/qubes-issues#10243)

Not sent: a non-security bug. The fix for it was part of the first version of QubesOS/qubes-mgmt-salt#50 and left that pull request in the revision of 14 Dec 2026, because it is a different problem. It stays in the tracker while non-security submissions are stopped.

## What breaks

When the management DispVM can't be used, qubesctl prints `ERROR (exception No such domain: 'disp-mgmt-<target>')` and the reason is lost. A user reported it in QubesOS/qubes-issues#10243 (September 2025, open, unassigned, no linked pull request): they expected "Not enough memory to start domain".

## Cause

`ManageVM.salt_call()` kills the DispVM in its cleanup. When qubesd has already removed the DispVM, `kill()` raises `QubesVMNotFoundError`. That exception leaves the `finally` block and replaces the one that was on its way out.

## What the live run showed

Qubes OS 4.3.2 on real hardware, qubes-core-dom0 4.3.53, `qubes-mgmt-salt-admin-tools` built from main (f3619c8a). The revision of #50 gives the same output in each row.

| Case | qubesd 4.3.53 | qubesctl prints |
|---|---|---|
| Start fails for lack of memory | keeps the halted DispVM | the real error: `Not enough memory to start domain 'disp-mgmt-<target>'` |
| Start fails after the domain exists (`qrexec_timeout` 3 on the management DVM template) | removes the DispVM | `No such domain: 'disp-mgmt-<target>'`; the real error, "Cannot connect to qrexec agent for 3 seconds", is only in the journal |
| DispVM killed while salt runs | removes the DispVM | `No such domain: 'disp-mgmt-<target>'` |

So on 4.3.53 the reporter's own case (memory) shows the real error, and the other two show the wrong one. From the source, not run: qubes-core-dom0 4.3.55 (in `current-testing` on 14 Dec) and main remove a DispVM whose start failed in every case (core-admin 3b2dcc1b and 4a97c1bf), so the memory case will print "No such domain" there as well.

Logs in the proof folder of #50: `startfail-main-no-memory.log`, `startfail-main-qrexec-timeout.log`, `dies-main.log`, and the same three names with `fix`.

## The fix

One more exception in the handler that already ignores a DispVM that isn't there to kill. On top of the revision of #50:

```diff
-                except qubesadmin.exc.QubesDaemonNoResponseError:
+                except (qubesadmin.exc.QubesVMNotFoundError,
+                        qubesadmin.exc.QubesDaemonNoResponseError):
                     pass
```

Not tested on top of the revision. The first version of #50 had this exception in the handler, and its record (`proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/`) showed "Not enough memory to start domain" where main printed "No such domain", on a 4.3.2 qubesd changed to remove the failed DispVM the way main does.

The other error in #10243 (`retcode: 126`, `Request refused`) comes from qrexec when the target itself can't start. This fix doesn't change it.

## When submissions resume

A pull request of its own on QubesOS/qubes-mgmt-salt with `Fixes QubesOS/qubes-issues#10243`, written and tested from scratch after #50 is merged or closed.
