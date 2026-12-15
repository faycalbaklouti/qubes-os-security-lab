Rebased onto main, keeping your reboot reservation: a successful `claim` now counts as a memory request, and the postponed balance also runs when a reservation expires, since this PR drops the frequent balances that used to release it. Both changes have new tests; the second commit's message is shorter, and the description is rewritten for this head with the new bare-metal runs.

Written with AI assistance.
