# RESPONSES, prose round 2 (RESUBMIT-V3-core-admin-1029-ben3-body), author Claude Opus 5.5

RESULT clean; the reader restated the lead. Title unchanged (0 cuts). 8 of the 10 body cuts taken as they are;
two are corrected on top:
1. "as `on_domain_started_net()` does for attach errors at startup" is wrong: that handler runs when a net qube
   starts (domain-start of the net qube), not at startup. Restored "when a net qube starts".
2. For the second time the cut reduced the qualification after ben's quoted sentence to "This can happen even on a
   change to none." Plan round 2 (blocking point 1) asked that the quoted sentence be followed by the qualification
   that the old interface *can* stay attached, because the live run doesn't show a retained interface. Restored in a
   shorter form: "The old vif can stay even on a change to none, and reapplying the default doesn't retry the
   detach."
Round 3 (the last) runs on body-r3.md, the exact text.
