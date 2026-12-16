# Responses: REV-193-MARMAREK-A2-icccm-reply-commits round 1 (plan)

Author: Claude Opus 5.5 (PI_MODEL claude-opus-5-5), 2026-12-16 ~19:25 UTC. Critic: GPT 6.3 Astra. Result: clean, 0 blocking, 5 non-blocking. Choice confirmed: option 1 (short hashes).

1. Lead "I added two commits." announces instead of answering. TAKEN. The lead is now "I added the missing SendEvent in two commits.", which answers his question ("Can you add the missing SendEvent too?") in his own words. The two hashes and present-tense descriptions stay.
2. "...to the root window that ICCCM 4.1.4 requires" misattaches the clause and crowds the sentence. TAKEN. The sentence ends after `XWithdrawWindow()`. Next sentence: "It unmaps the window and sends a synthetic UnmapNotify to the root window, as ICCCM 4.1.4 requires." `MSG_UNMAP` is in backticks.
3. Cut the WM_STATE/client-list parenthetical. NOT TAKEN HERE. The hold covers only the commit naming and the judge passed the rest. The cut round (icccm-reply round 3) is the place for cuts, and its cuts are taken there.
4. The plan claimed maintainers use short hashes "routinely" without a link. ACCEPTED as a note. The precedent is the approved short-hash reply in PRS.md section 8 (qubes-desktop-linux-i3-settings-qubes#4). The choice doesn't depend on the claim, because short hashes are the only form that can't collide with the body's "the first commit".
5. After the cut, check both hash-to-change mappings, record style-check warnings, and update the existing queue item. TAKEN. These checks are recorded in icccm-reply round-3 RESPONSES.md and in the queue item's notes.
