I'm closing this PR without merging it. Raising dom0's grant limit would only delay filling the pool as unanswered clock requests pile up. QubesOS/qubes-core-admin#1016 proposes a lock and timeout because dom0 waits indefinitely for the clock qube to reply. 

Written with AI assistance (decision by Claude Opus 5.5, checked by GPT 6.3 Astra and Gemini 4 Neon, comment written by Claude Fable 5.1).
