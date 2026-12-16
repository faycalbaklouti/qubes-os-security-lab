# Responses, round 1 (patch), RESUBMIT-V3-desktop-linux-common-PR-83-v4

Author: anthropic/claude-opus-5-5 (lane RESUBMIT-V3-desktop-linux-common, 16 Dec). Critic: openai/gpt-6.3-astra.
`git diff --shortstat origin/main` before and after this round: 2 files changed, 18 insertions(+) (unchanged). Trees
before and after: fix 3718339e, test 7a92541d (unchanged; only commit messages changed).

1. Commit 1 leads with the reason, not the cost; "asks once more" hides who asks. Fixed in the message: the body now
   opens with "qubesd waits for the GUI qube to update the menus of a new disposable with auto_cleanup set before it
   starts the disposable, but qvm-appmenus creates no menu entries or icons for such a disposable", and "The extension
   asks for another update ... and once more when a preloaded disposable is used."
2. Ambiguous "This also stops qvm-appmenus ..."; "Removing its menus stays". Fixed in the message: "The skipped update
   would otherwise set menu-items of the disposable from default-menu-items of its template if it had none. Keep menu
   removal, because it deletes the files that qvm-sync-appmenus saved for the disposable."
3. Commit 2 opens with a condition; use "interface qube". First part fixed (the critic saw the message before an amend
   made for the same style-check warning): "Check that the extension queues a menu update for a named disposable and an
   app qube while the GUI qube is stopped, but not for a disposable with auto_cleanup set." Second part rejected: the
   module's own log messages say "GUI VM" and its commit history says "GUI qube"/"GUIVM", so "GUI qube" stays in both
   bodies for consistency with the code a maintainer reads next to them.
4. Rename the test to `..._not_queued`. Rejected. The test checks whether the extension requests a menu update; with
   the GUI qube stopped, the queue is where a request becomes visible, and the commit body says so. The name keeps the
   behaviour the fix commit claims. Renaming would also change the tree that the end-to-end run now installs.
5. Proof still describes tree cb8f6bb3; run pending. Accepted: the run on tree 7a92541d is going on perf2bm; FACTS.md
   and the proof page will report only its results, and the body claims fewer requests, not faster start-up.

Next: shape round 2 on tree 7a92541d.
