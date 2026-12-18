1. This documents two fixes for the Qubes GUI daemon. One protects the visual cues that identify a window's qube; the other prevents a desktop configuration mismatch from closing all that qube's windows. The first fix has merged upstream, and the second is still under review.

2. A compromised qube can hide its own name and three sides of its coloured frame, making it harder for users to identify the window's origin. Minimized windows can also remain framed after withdrawal, preventing later popups. Separately, a dom0 X client can cause a work-area mismatch that closes all windows belonging to a qube. No security impact was demonstrated for that mismatch.

3. The first commit prevents a framed window from becoming override-redirect, handles withdrawal of minimized windows, and corrects how the daemon tracks pending map requests. The second keeps the daemon running when the desktop number and available work-area entries disagree.

4. Changing override-redirect while a window is mapped can leave it without either frame. Unmapping it first avoids that state. Tracking map notifications from the attribute query onward also accounts for the window manager mapping the window before the daemon does. The reason for the particular implementation of the second fix is not stated.

5. I'd check whether the six published patches still correspond to the merged security fix and the open crash fix. Does the revised series have a live test of the work-area mismatch against an unmodified stock package? Trace 42 establishes the security result, but the live evidence cited for the crash uses an earlier revision and a patched baseline. I'd also ask whether the instructions for `>= v4.3.20` should exclude versions that already contain the first fix.

6. I would have skipped these sentences:

   - “Trace 42 changed no files.”
   - “The commit also takes the optional `F2` (the `attr_serial` threshold on the normal path of `handle_map()`) and `F4` (two comments back on their functions), and its message is reworded for `F3`.”
   - “Commit 2/2 is unchanged (same `git patch-id`).”
   - “The first review gave all six files code PASS in round 2; the second passed `6/6`.”
   - “Upstream `qubes-gui-daemon` changed after the freshness check at 13:14 UTC on 5 December 2026.”
   - “Upstream `qubes-gui-daemon` moved on both branches; every other repository of this stage was unchanged at 19:03, 19:40 and 20:28 UTC.”
   - “Added in the close-out of 5 December 2026.”
   - “That is the same text as in the verified-stack files on the tested base.”
   - “The script stops on any other conflict shape; there was none.”
   - “Same 16 hunks in the same functions.”
   - “Two hostile code reviews from different model families passed the 6 revised files (6–8 December 2026; lab-assisted, not live).”

7. There is no collapsed “Testing and verification” section. The test results are already visible. I'd open one if it collected the decisive before-and-after results for the revised patches and identified which tests ran live. I wouldn't open “Review records” unless I needed to resolve a specific discrepancy.
