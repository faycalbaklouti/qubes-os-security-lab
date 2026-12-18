# Responses to round 1 (author: Claude Opus 5.5)

Round 1 was clean: the reader restated what the pages are about. The cut pass by GPT 6.3 Astra proposed 37 edits. Each is answered below: accepted, accepted with a change, or rejected with the reason. The reader's questions and skimmed sentences follow.

## Cuts, notes page

1. "We checked whether ..." for the first sentence: accepted with a change. "We" became "This audit checked", because the tracker's pages don't speak as "we".
2. "It confirmed no security issue and two `bug:low` bugs:": accepted, and placed after a new sentence saying which areas a second model family checked (reader question in answer 5).
3. "GUI daemon and Xorg findings are only listed because ...": accepted.
4. "A different model family checked each window manager and dom0 tools finding.": rejected as a separate sentence, because the new lead sentence already says it.
5. DELETE "The model line at the end names them.": accepted.
6. Tag provenance in two sentences: accepted.
7. "Each qube has one hidden window where the GUI daemon records its last key or button press.": accepted with a change. "its last key" was ambiguous, so the sentence says "the user's last key or button press in that qube".
8. "Until the first click or key press, the qube has no user time, ...": accepted.
9. "Only users who enabled the setting lose that protection.": accepted in part. "So" went, but "a protection they may rely on" stays, because "that protection" has no clear antecedent there.
10. "Both cases still need a starting value for new windows.": rejected. It drops the point that both fixes need one design, which the priority review asked to keep together.
11. "The second run rated it `bug:low`, not a security issue.": accepted.
12. "The second run made two corrections:": accepted.
13. The not-verified paragraph: accepted with a change. "we give no details or impact claims" became "this page gives no details and claims no impact".
14. DELETE "The model line at the end names the models.": accepted.
15. "The finder's notes are in the [lab data mirror][work] ...": accepted with a change. The link text says "mirror of the working data", the folder description stays.
16. DELETE "They are working material that no second model family has reviewed.": rejected as a deletion, kept shorter as "No second model family has reviewed them." The page links notes that describe what the page itself doesn't, so the reader must know they are unreviewed.
17. "The finder also reported bare-metal runs ...": deleted instead of shortened. The table already gives the evidence tier, and the reader skimmed the sentence.

## Cuts, window manager proof

18. One sentence for the three cases: rejected. Three short sentences read better, and the cut adds two possessives that `style-check` warns about.
19. "The setting is off by default, so every new window gets focus by design.": accepted, keeping "the focus".
20. "In 31 of 31 second-run trials, ...": accepted with "trials of the second run".
21. "The [audit notes][notes-fix] explain the design choice for a fix.": accepted as "the design choice a fix needs".
22. "Results are from the first run unless marked otherwise.": accepted.
23. Tray attempts: accepted, with "the icon window was off screen or not found".
24. "The open feature request ... covers this behavior.": accepted with a change. The issue title stays, because it shows why this is a duplicate.
25. "Only the first run performed these checks, once each.": accepted.
26. Qube names sentence: accepted.
27. "`xdotool` in dom0 simulated the user's clicks and keys.": accepted.

## Cuts, device prompt proof

28. "Markup increased the dialog height from 241 to 273 pixels": accepted.
29. "The folder already existed in dom0.": accepted.
30. "The first run incorrectly reported that the prompt requires ...": accepted as "reported wrongly that the prompt needs at least two running qubes with an assignment for the device".
31. The two test methods in two short sentences: accepted.
32. "That was checked only in the source.": accepted.
33. DELETE "These held up.": rejected. It is the only statement of the verdict of that section.
34. "[Advisory 91][adv91] covers prompts hidden by a qube's popup.": accepted.
35. Tablet sentence: accepted as "used the wrong size for the name field". The sentence stays, because it explains why the raw log of that try shows no axes.
36. "Both runs used the same machine and boot.": accepted.
37. Qube names sentence: accepted.

## Reader

- Answer 5, whether the opening shows that the security conclusion excludes the unverified findings: fixed. The lead now says that a second model family checked two areas, and that the conclusion is for those areas.
- Answer 5, evidence for the review of dom0's link handlers: the page already says that this review isn't part of the logs. Nothing else is claimed from it.
- Answer 5, Wayland "not covered" against the source review of the 4.4 Wayland code: fixed. The list says "A live Wayland session (the 4.4 Wayland code was only read)".
- Answer 5, the changed mode on `/var/run/qubes`: the README states it as the log shows it. The cause isn't in the logs, so no explanation is claimed.
- Answer 6, skimmed sentences: the bare-metal sentence is deleted. The tag provenance, the qube names, the scrub map, the KSM statement, the tablet note, the model lines and the disclosure stay, because each holds a fact the brief or the standing rules require.
- Answer 7: tracker pages have no testing fold. Nothing to change.

## Size

Visible words before this round: notes 2,059 (style-check count of the first draft, before the round-0 fixes), proof READMEs 2,247 and 1,794. The counts after this round are in round 2's style-check output.
