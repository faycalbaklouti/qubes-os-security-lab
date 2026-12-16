# Round 2 (prose) responses: RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356
Critic: GPT 6.3 Astra (cut and reader). Author: Claude Opus 5.5.

## body.md (reader: 0 blocking points)
- Cuts 1, 2, 4, 5, 6, 7, 8, 9: accepted as cut.
- Cut 3 ("Only the test qube's daemon saw the bad values; the others were paused."): reverted to "In my test the other qubes' daemons were paused, so only the test qube's daemon saw the bad values." Reason: the cut dropped "In my test", the scope of the observation (T7), and brought in a semicolon (S6).
- Reader answer 6, "Workaround: none tested.": deleted.
- Reader answer 6, "Every running qube can lose its windows.": kept. It is the safety warning before steps that run in dom0, which round 1 made blocking.
- Reader answer 6, "The xterm disappears.": kept. It is the observed Actual behaviour.
- Reader answer 6, disclosure: kept (always stays).
- Reader answers 5 and 7 (normal desktop switching with the fix): belong to the PR QubesOS/qubes-gui-daemon#196, whose body has the regression table; the issue points there.

## title.txt (reader: 2 open points, 3 and 4 "not stated")
Rejected, and the title change is dropped. The reader could not find what the change does or why in the title. D3.3 says an issue title never states the fix, so a title cannot answer those two questions. The title change was only a non-blocking suggestion in round 1. The existing title already states the symptom without a component prefix, so it stays as it is. Round 3 judges body.md alone.
