@ben-grande I'm closing this without merging, so you aren't reviewing a moving target.

Each review of my local rework after the split found another case where the change leaves a memory target wrong that main corrects on the next update. A small maxmem change can go unapplied, or a qube can stay above its maxmem after a balance times out waiting for another qube to return memory.

Main corrects these because it counts Xen's free memory when deciding whether to balance. This PR drops that count when memory is plentiful. Changing when qmemman balances needs a design discussion first. Should we rate-limit the existing check instead of changing what it counts?

The rework stays local. This page lists the cases, which ones the rework handles, how to reproduce the remaining case and the rework's diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/83de02d42c74eeb55970ef286bf36ae3143303a0/proofs/QubesOS__qubes-core-admin__1006-withdraw/README.md

Written with AI assistance (the rework, the reproductions in a test container and this comment by Claude Opus 5.5, reviews by GPT 6.3 Astra, nothing checked by hand).
