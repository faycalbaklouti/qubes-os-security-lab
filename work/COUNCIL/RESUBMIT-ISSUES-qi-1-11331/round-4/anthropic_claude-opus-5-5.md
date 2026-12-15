BLOCKING: none

NON-BLOCKING:
- Only the two changes described differ from round 3 | No change. `diff -u round-3/inputs/body.md round-4/inputs/body.md` shows two hunks: step 2 now names `sys-firewall`, and the harness sentence now links `#L205-L206`. The fold still matches `fold-4.3.15.txt` byte for byte. The proof README changed in one place only: its review list now ends with "and Claude Opus 5.5".
- The new anchor supports the sentence | No change. In the log at tracker commit d99ad3f, line 205 is `--- [r43 pre] Build & run Wave 2 qrexec ASan/UBSan test ---`. Line 206 is `.../t11331a-r43-pkih/pre/daemon/qrexec-daemon.c:611:13: runtime error: index 256 out of bounds for type 'struct _policy_pending[256]'`. That is the R4.3 tree, before the fix, in a UBSan build in a harness, and it is the read past the table. It matches the "Code" link and the `qrexec-daemon.c:611` in the fold. The `main` build at line 36 shows the same thing, so "Only" is still true as a contrast with the live run.
- Code link and version | No change. Tag `v4.3.15` (tag object 3b27485) points to commit 205db68abd6d. Lines 603-612 at that commit are the `i <= policy_pending_max` search loop and the `LOG(ERROR, ... policy_pending[i].params.ident)` line that the summary describes.
- Quoted sentences | No change. None of the four comments (HW42, ryrona2 and our two) quotes a sentence from the body. The "Split on 12 Dec" note goes, and that matches the split comment and #11399.
- Style-check INFO S2 (heavy_subject) on "Only a UBSan build in [a test harness](...) reported the read past the table." | Leave it. Round 3 settled this wording (GPT N5). `style-check --kind issue` exits 0 with only the known title-prefix WARN, which the brief fixes.
- `TRACKER_SHA` in both links after the fold | Before the `PATCH`, the judge publishes `proof-for-publish/QubesOS__qubes-issues__11331__stock-4.3.15/`, puts the tracker commit in place of both tokens, and opens both links while logged out. The body must not be posted while the token is still in it.

CHOICE: n/a. The body offers no options. The plan's option A (a short pointer issue with one fold and the fix link) is what ben-grande asked for on 12 Dec ("better explained with a PR"), and it answers HW42's and ryrona2's comments on this issue.

VERDICT: ready
