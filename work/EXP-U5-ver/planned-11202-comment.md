The fix (7ca6dd713b5a, "icon-receiver: limit connections per qube") is on `main` but not on `release4.3`. The numpy commit from the same PR was cherry-picked there as 2e88c4f, so qubes-gui-daemon 4.3.20 still has no per-qube connection limit. `git cherry-pick -x 7ca6dd713b5a` applies cleanly on `release4.3` if you want the backport.

Written with AI assistance.
