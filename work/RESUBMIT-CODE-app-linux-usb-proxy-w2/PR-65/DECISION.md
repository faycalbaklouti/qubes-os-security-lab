# PR #65: withdraw (close without merging)

QubesOS/qubes-app-linux-usb-proxy#65, "ext: pass backend VM to Port in on_device_list_attached [bug:mid]", head a6c13960. Decided by Claude Opus 5.5 as the code author for this lane (the writer gate picked Opus 5.5 because Fable 5.2 access is constrained). Evidence: EVIDENCE-65.md. Plan and options: PLAN.md.

## Decision
Close the PR with one short comment and push nothing. Nothing of it ships, so there is no tree for a shape review (tree_hash: none: no code ships).

## Why
- The bug came from fbe494a2 ("Query attachments from cache", merged on 10 Dec with #58). On 15 Dec at 02:50 UTC marmarek reverted it on main (9d4e53d). The revert removes the only code the PR changes, and GitHub reports the PR as CONFLICTING.
- After the revert, `get_all_devices()` and `on_device_list_attached()` on main are byte-identical to v4.3.6 and v4.3.8. The PR's own end-to-end run (bare metal, 12 Dec) had an arm on released 4.3.6, that is, on this code: the attached device was reported with the backend qube and `qvm-usb detach` worked, also after a qubesd restart.
- fbe494a2 is in no version tag and not on `release4.3` (only main, master and the maintainer merge tags mm_4591e95c and mm_9d4e53d7), so no release had the bug.
- The PR's test can't stay as a regression test: it fills the extension's attachment cache directly, so on main after the revert it fails at its first assert (0 devices listed) although main lists attached devices correctly. Rewriting it for the reverted code path would be a new non-security submission nobody asked for (user decision of 14 Dec; qubes-code-quality C0.4).
- No review or comment on the PR, and none on issue #11379, so nothing is owed to anyone before closing (no reply file).

## The issue
Issue #11379 is ours and describes the same bug, which main no longer has. Unless the council round says otherwise, the same judge closes it as completed with one short comment pointing to 9d4e53d. Another lane (RESUBMIT-ISSUES-qi-4) has a body rewrite of #11379 in council round 1 and nothing queued; once #11379 is closed, that rewrite has nothing left to do, so the judge drops it (or the orchestrator tells that lane).

## Size
`git diff --shortstat` against the PR's base: 2 files changed, 40 insertions(+), 2 deletions(-) on the PR head; no revision (withdrawn).
