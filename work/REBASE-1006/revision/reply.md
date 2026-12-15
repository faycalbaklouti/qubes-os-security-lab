Rebased onto main, with a shorter message for commit 2. Besides resolving the conflicts, commit 2 now treats a successful `claim` like a memory request, so a postponed balance waits until the restarted qube is registered, and it runs the postponed balance when a reboot reservation expires, so unclaimed memory is still released after 15 s.

Written with AI assistance.
