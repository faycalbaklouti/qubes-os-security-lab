# QubesOS/qubes-gui-daemon#198

pulse: disconnect mic stream on detach when vchan stalls [sec:high]

Decision: left as is.

Grounds are clear: a compromised qube that reads its mic vchan slowly keeps dom0 recording after the user detaches the mic. Not edited; listed for re-judging because of the claim's size (see re-judge list).
