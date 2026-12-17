# RESPONSES, prose round 1 (RESUBMIT-V3-core-admin-1029-ben3-body), author Claude Opus 5.5

RESULT clean; the reader restated the lead of the title and the body. The title stays (0 cuts). All 10 body cuts
taken, with two scope fixes on top, each checked against what an earlier round narrowed:
1. The draft paragraph's cut dropped "The qube whose detach failed can keep its old interface"; plan round 2
   (blocking point 1) asked for that qualification right after ben's quoted sentence, because the live run doesn't
   show a retained interface. Restored as "The qube whose detach failed can keep its old vif, even on a change to
   none, and reapplying the default doesn't retry the detach." The open point is now a declarative sentence.
2. "it returned immediately because the template's libvirt XML had no interface" states an inference as an
   observation; the run only recorded that the template had no interface before each switch. Restored as "That call
   finds no interface and returns, and the host's running template had none in its libvirt XML before each switch."
Round 2 runs on body-r2.md, the exact text.
