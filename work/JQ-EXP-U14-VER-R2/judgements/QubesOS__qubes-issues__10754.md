# Judgement: diagnosis comment on QubesOS/qubes-issues#10754 (posted as issuecomment-7690929767)

The issue is open, unassigned and labelled "needs diagnosis"; the last comment is rustybird's from 8 March and none is ours. A maintainer needs to see whether the reported problem still exists, so the comment now opens with the answer: two of the symptoms happen with 4.3.24 and are gone in 4.3.26, fixed by qubes-desktop-linux-manager#293 (first in 4.3.25).

Changes made: removed the closing question to the reporter (the brief says the comment asks for nothing and should let a maintainer close the issue). Moved the two tray screenshots into a fold, because they also show entries from earlier steps that need explaining. Added one sentence saying the Application Finder symptom from the comments wasn't checked. Replaced "the version named above" by "the version reported above".

Facts checked before posting: #293 merged 7 Feb, says "Fixes QubesOS/qubes-issues#10618", and d1d371d is in v4.3.24...v4.3.25. The 4.3.26 package reached the stable repository on 21 July (updates-status#6787). #10618 is "can't attach device to dvm after starting its template". The visible text is 13 lines; the traces stay folded.
