@ben-grande I'm closing this without merging, so you aren't reviewing a moving target.

After the split I kept reworking the change locally. Each review of the rework found another case where the change leaves a memory target wrong, while main corrects it on the next update. One example is a small maxmem change that is never applied. Another is a qube left above its maxmem after a balance timed out waiting for another qube to give memory back.

Main corrects these because it counts Xen's free memory when it decides whether to balance. That is exactly the count this PR drops when memory is plentiful. I think changing when qmemman balances needs a design discussion first. For example, should a rate limit sit in front of the existing check instead of changing what the check counts?

I haven't pushed anything new, and the branch stays as it is. This page lists the cases, shows which ones the rework handles and gives a reproduction for the one still open. It also has the rework's diff: PROOF_URL
