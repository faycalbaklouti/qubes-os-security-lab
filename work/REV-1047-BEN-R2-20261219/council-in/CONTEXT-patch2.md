# Context: patch round 2 of REV-1047-BEN-R2 (QubesOS/qubes-core-admin#1047)
Round 1 (GPT 6.3 Astra) was clean, with two non-blocking wording points on the commit messages. Both were taken with the
critic's wording: commit 1 now says "Cache the first successful read, as start_time does. The mode changes only when dom0
reboots, which also restarts qubesd. Retry failed reads on the next access."; commit 2 says "Repeated accesses open the
file only once." Code and tests are unchanged: tree 2cd6633452328da91302d525adca556e6f17c4a5, the tree the shape round
(ship) reviewed. Judge only the two commit messages and whether they match the diff.
