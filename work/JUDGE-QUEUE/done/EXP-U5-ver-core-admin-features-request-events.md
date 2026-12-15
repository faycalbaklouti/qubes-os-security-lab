# EXP-U5-ver-core-admin-features-request-events (judge JQ17-U5)

Posted: https://github.com/QubesOS/qubes-core-admin/pull/1022 ("api/admin: don't send features-request on admin.Events [bug:mid]")
Branch faycalbaklouti:fix/admin-events-features-request, signed commit c15d3ca229fe20f78dc8081f69bd0a73686f367f (C639016166787AC6).
Checks: code-signing success, commit verified, Read the Docs success, GitLab CI pending at post time, maintainer-tag pending (normal).

Freshness/duplicates: main still d6f47cb4 (lane base); no open/closed core-admin PR or qubes-issues ticket on features-request in admin.Events or LimitOverrunError.
Maintainer view: only in-qubesd extensions handle features-request (core_features, services, windows, supported_features, whonix, kicksecure addons, openqa qubesteststub: all @qubes.ext.handler); no qubes-* client subscribes over admin.Events. One-line filter next to domain-is-fully-usable is the idiomatic minimal fix.
Priority: [bug:mid] kept (default @anyvm policy, kills qvm-start-daemon until relogin; DoS only).

Changes vs the lane's plan:
- Test renamed test_276 -> test_278 and moved after test_277: main already has test_276_stats_client_close_no_output.
- Commit message: dropped "leaves the qui widgets on an error dialog" (widgets not run in the live test).
- Body: 2 folds instead of 6 (live run with patched-qubesd journal lines; my CI rerun). Companion client trace, restore and full journal left to the proof link. Lab qube name scrubbed to test-vm, internal lane tag removed. Table explains why the stock daemon first looked alive (died a few seconds later, before the restart).
- Re-ran CI on the final tree (JQ17-U5/ci.log): black clean, pylint 10.00, events tests 8 pass, test_278 fails with fix reverted, full api_admin 35 failures both on plain main and with the change. Cherry-picks cleanly onto upstream release4.3 8c29e525. merge-tree: no new conflicts with open PRs (1013/939/970 conflict with plain main too).
