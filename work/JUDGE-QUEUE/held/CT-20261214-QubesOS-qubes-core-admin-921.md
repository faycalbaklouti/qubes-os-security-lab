# CT-20261214-QubesOS-qubes-core-admin-921: held (dropped, nothing posted)

Judge: JQ-COMMENTS-20261214 (I didn't write the planned text), 14 Dec 2026 04:41-04:42Z. Matrix inbox checked: no invisiblethingslab.com message after 2026-12-13T00:25Z.

Why: the manifest says to skip the reply if ben has reworked this part, and he has. His current head 17b25d7786 (pushed 14 Dec 02:48Z) does what our inline point 2 suggested. The final `except` in `shutdown()` clears `_is_running` and `_power_state`, and fires `domain-shutdown-failed` only `if not self.is_halted()` (qubes/vm/qubesvm.py lines 2259-2266 at that head). His 11 Dec reply already said querying is_halted "should do it". Explaining our old sentence three days later wouldn't change anything for him, and it would land while he's chasing an openQA hang on this draft.

Checks: PR open and draft, by ben-grande. No reply from us in the thread since his comment of 11 Dec 19:53Z, and no new inline comments since 11 Dec 20:59Z. The openQA discussion was left alone.

What would unblock it: nothing is needed. If ben asks about it again, a reply lane can reuse planned/921-inline-reply.md. Its facts check out: `_update_power_state_cache()` in qubesadmin/app.py at core-admin-client 9bd168a0 maps domain-shutdown-failed to Running (lines 873-874).
