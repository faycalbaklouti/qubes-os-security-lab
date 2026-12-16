# PR #65: withdraw (close unmerged), and close QubesOS/qubes-issues#11379 as completed

QubesOS/qubes-app-linux-usb-proxy#65, "ext: pass backend VM to Port in on_device_list_attached [bug:mid]", head a6c13960, base main. Decided by Claude Opus 5.5 (this lane, the writer gate's model while Fable 5.2 access is constrained). This agrees with the earlier rework RESUBMIT-CODE-app-linux-usb-proxy-w2 (Claude Opus 5.5), whose plan council ended clean on the same choice but which queued nothing.

## Decision
Neither keep nor rewrite: no code ships. Close #65 unmerged with a one-sentence comment, and close our issue #11379 as completed with a two-sentence comment, both linking the revert. One queue item (kind close-with-comment, as CLOSE-11414). No branch push, no bundle, no PR body.

## Why
- The bug came from fbe494a2 ("Query attachments from cache", merged with #58 on 10 Dec). On 15 Dec marmarek reverted it on main (9d4e53d) because it "broke listing attached devices" (his comment on #58, discussion_r4923444159). The revert removes the code #65 changes, and GitHub reports #65 as conflicting.
- The revert removed the code that #65 changes: on main, on_device_list_attached, get_all_devices, attachment and on_device_detach_usb are AST-identical to v4.3.6 and v4.3.8 (checked in this lane, NOTES.md).
- The 12 Dec end-to-end run already had an arm on released 4.3.6, that is on this code: the attached device was reported with the backend qube and qvm-usb detach worked, also after a qubesd restart (proof README at tracker 380457208f).
- The cache change (fbe494a2) never reached `release4.3` (its head is ae8b6034 "version 4.3.8" from 8 Dec; fbe494a2 is not an ancestor), so no backport is needed there. It is in no version tag.
- The PR's unit test can't stay as a test-only PR: it fills devices_cache directly, which main no longer reads, so it fails on main (0 devices listed) although main is correct (w2 EVIDENCE-65.md, run B2). A rewritten regression test would be a new non-security submission nobody asked for (user, 14 Dec; qubes-code-quality C0.2, C0.4); openQA's TC_20_USBProxy_core3 already caught this regression.
- The patch a6c13960 was written by Gemini 4 Carbon (RESUBMIT-ATTRIB), so even a kept version would have needed a full Claude rewrite.
- Nobody reviewed or commented on #65 or #11379, so no reply is owed (no reply_file).

## Shape round
None: no tree ships (tree_hash: none). The standard "clean shape round on the final tree" has no tree to apply to; this is the recorded reason.

## Size
`git diff --shortstat` of the PR head against its base 4591e95: 2 files changed, 40 insertions(+), 2 deletions(-). After: nothing (withdrawn).

## Kind
[bug:mid] stays on the closed items; no re-judge needed for a withdrawal. No security claim.
