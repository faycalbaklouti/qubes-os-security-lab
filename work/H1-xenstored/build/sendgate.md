
## Send gate (added after the 2026-12-12 end-to-end rule)

The kit is ready but **on hold**. The new rule requires an end-to-end proof before any mailed patch goes out, and this lane has only harness evidence.

The run that would satisfy it:

1. Build upstream Xen `staging` with C xenstored and a Linux stubdomain.
2. Boot it nested in a throwaway KVM VM on AWS.
3. Start an HVM guest with `device_model_stubdomain_override=1`.
4. Have the guest leave a partial xenstore request, call `SHUTDOWN_soft_reset`, and write to its ring after the soft reset.
5. Run xenstored under ASan, or watch for a crash, before and after the kit.
6. Normal-use checks: create and destroy the guest, and do a soft reset without a stubdomain.

The Qubes lab can't stand in for this, because Qubes libxl stops the soft reset before `XS_INTRODUCE`.

The 05 and 08 Cc follow-ups don't add a new patch, so the rule doesn't block them.
