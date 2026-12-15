### [review_comments] ben-grande at 2026-12-10T18:46:12Z path=qubes/qmemman/systemstate.py line=107 commit=221dc04d in_reply_to=None
--- diff hunk ---
@@ -85,6 +99,15 @@ def add_domain(self, domid) -> None:
     def del_domain(self, domid) -> None:
         self.log.debug("del_domain(domid={!r})".format(domid))
         self.dom_dict.pop(domid)
+        self.last_balance_used.pop(domid, None)
+
+    def has_unknown_domains(self) -> bool:
--- end hunk ---

When does this happen?

### [reviews] ben-grande at 2026-12-10T18:46:12Z state=COMMENTED commit=221dc04d



### [issue_comments] ben-grande at 2026-12-10T18:46:16Z

I didn't check the code. Please split the commit into separate ones.

- one for the tests before your change
- one for the changes you made, including relevant tests.

Could you please write the PR description and commit messages instead of making AI do it? It is pretty hard to read those things as it is.

### [review_comments] faycalbaklouti at 2026-12-10T18:52:38Z path=qubes/qmemman/systemstate.py line=107 commit=221dc04d in_reply_to=4877407282
--- diff hunk ---
@@ -85,6 +99,15 @@ def add_domain(self, domid) -> None:
     def del_domain(self, domid) -> None:
         self.log.debug("del_domain(domid={!r})".format(domid))
         self.dom_dict.pop(domid)
+        self.last_balance_used.pop(domid, None)
+
+    def has_unknown_domains(self) -> bool:
--- end hunk ---

During VM startup: `qubesd` asks `qmemmand` to free memory via `do_balloon()`, then disconnects (which sets `force_refresh_domain_list = True`) and creates the new Xen domain. Between domain creation and `XSWatcher` processing the XenStore watch to call `add_domain()`, Xen has the new non-dying domain in `xc.domain_getinfo()` while it is not in `self.dom_dict` yet.

Checking `has_unknown_domains()` stops the deferred balance timer from giving that newly freed memory back to existing qubes before `XSWatcher` registers the new domain (QubesOS/qubes-issues#1389). If startup failed before creating any domain, it returns `False` so the timer clears the stale flag instead of staying stuck.

Written with AI assistance.

### [reviews] faycalbaklouti at 2026-12-10T18:52:39Z state=COMMENTED commit=1e4ff38c



### [issue_comments] faycalbaklouti at 2026-12-10T18:52:40Z

Sorry for the hard-to-read text and the noise. I'm doing my best to make these shorter and clearer. I'm running a security and stability audit on Qubes OS and checking that fixes don't break existing functionality, and as one person already burned out juggling other work, I just don't have the bandwidth to write and file all of these manually. The goal is only to get the findings and tested fixes out there. There's no urgency on any of this, so please don't feel any pressure to review or merge anything and take whatever time you need.

Split the branch into two commits on top of current `main` (Commit 1 adds the 5 baseline tests that pass before the change; Commit 2 has the rate-limiting change and its 25 tests) and rewrote the commit messages and PR description to be shorter and clearer.

Written with AI assistance.
