# Responses to plan round 2 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. A failed detach that a retry doesn't repair. Accepted.
   - Added the retries to the experiment (work/scratch_detach_fail.py, results in work/retry-results.txt; detach raises `libvirtError` once, then succeeds):

     | Case | `main` after failure | `main` retry | M1 after failure | M1 retry |
     |---|---|---|---|---|
     | `vm.netvm` to another net qube | refused, netvm1 | detach, netvm2 | netvm2 set, old vif | detach runs, repaired |
     | `vm.netvm` to none | refused, netvm1 | detach, none | none set, old vif | no detach, not repaired |
     | `default_netvm` change | refused, default netvm1 | detach for both qubes | default netvm2, old vifs | no detach for them, not repaired |

   - Tried deciding the detach from the live interface instead of `oldvalue` (detach whenever the qube runs and isn't paused): it repairs the "none" retry, but `test_145` ("connecting netvm again") and `test_209` assert no detach for a qube that had no net qube, which is behaviour, not the bug, so it isn't the fix. The `default_netvm` retry can't be repaired in this handler at all, because an unchanged default fires no `property-set:netvm` (that is also what fixes the same-value disconnect).
   - So, as suggested: the handler move goes out as a draft PR, not as ready to merge. Its body states the two cases in one visible sentence with a direct question (how should a failed detach in `property-set:netvm` be handled: accept it as a reported error like a failed attach today, or make it fail closed), and the reply in the app.py thread links the draft and asks the same. I don't claim the existing `attach_network()` failure is equivalent; the body says only that a failed attach already happens after the write.

## Non-blocking

- A versus B/C: agreed, no change.
- T1: agreed; the initial ping, the asserted `test0 down` and the stubdomain vif checks stay; #1029 keeps both `Requires:` links.
- Windows: agreed. The net.py reply asks whether a backend assertion is enough (which net qube the vif uses, even when Windows loses its address) or whether he wants the QWT jobs (T3). The proof page reports the unassisted Windows result and the result after rerunning `network-setup.exe` separately.
- M1 apart from the failure path: agreed; it matches the reviewed branch (stopped-provider check in `pre-set`, both writes in `set`, the original deferred value kept, detach before the `None` return, `property-set` fired for a deferred removal, `oldvalue_running` reused, stale comment removed).
- Unit tests and proof: agreed; provider-restart cases (`test_112`, `test_113`, `test_114`) join the regression run; the proof page keeps the installed-RPM arms apart from the `PYTHONPATH` integration runs.
- Commits: agreed; one `tests:` commit on #1029, fix and its tests separate on the new branch.
- Wording, all accepted and applied: "Windows lost its configured address after the switch on stock packages" (no cause claimed); "The unit test makes libvirt report a detach failure. A timeout alone triggers forced removal in libxl."; the #1029 commit body now says "Without the Xen PV network driver, the HVM keeps its emulated card. Traffic then goes through the stubdomain's vif." with "net qube" in prose and `netvm` for the property (also in the `test_116` docstring); the unit-test commit body is now the suggested two sentences.
- Presentation: agreed; behaviour first, the failed-detach consequence visible in the new PR, testing in the bold fold, decisive trace folds, references and disclosure last, one reply per thread.
