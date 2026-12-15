# Judgement: planned qubes-desktop-linux-manager PR for qubes-issues#8753 (held for spacing)

The lane's lead was right: Global Config shows the old value after Apply for three settings, and the next Apply undoes two of them. It says plainly, without arguing, that #8753 was closed in July as probably fixed but still happens with 4.3.26. "Fixes QubesOS/qubes-issues#8753" is correct, because the commit resolves both reported symptoms.

Changes made: "The first two are" became "The first two were reported as". The table went to two columns, and the third run became a log link instead of a 9 KB fold. The memory row names the second field. The long "Tested" paragraph was split in two. All four screenshots were checked by eye (update proxy and exceptions, before and after) and stay visible; the red policy notice in the exceptions captures is explained in the text.

Maintainer view: one line per save() in three handlers, the same pattern UpdateCheckerHandler.save() already uses for its other values. The test-mock change (get_values returns a copy) is needed for the memory test to see the bug, and the body explains why. #345 (hippalectryon-0) changes the same function and merges cleanly. #297 (ben-grande, open) was in the lane's merge check.

Priority [bug:mid]: a saved setting is silently undone by the next Apply on the same page (a qube taken out of update checks is checked again, a memory value goes back), the window shows the wrong value right after Apply, and a user reported it at P: default. Low is arguable because the first Apply saves correctly, but silent loss of a saved setting in the main settings tool is more than cosmetic.
