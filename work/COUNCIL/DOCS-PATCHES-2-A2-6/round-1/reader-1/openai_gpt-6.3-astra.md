1. This page documents two fixes for `qubes-gui-daemon` and the tests behind them. The window identification fix shipped in 4.3.21 in the testing repositories. The fix for a crash when desktop properties disagree is still awaiting review.

2. On 4.3.18 and 4.3.20, a compromised qube can hide its name and most of its coloured frame, making it harder for users to tell which qube owns a window. A minimized window can also remain framed after the qube unmaps it, preventing a later popup. Separately, inconsistent desktop properties can close every window belonging to the affected qube. Only a dom0 X client can create that mismatch.

3. The first commit prevents a qube from bypassing window management while its window is still framed and fixes withdrawal of minimized windows. The second keeps `qubes-guid` running when the current desktop has no corresponding work-area entry.

4. Changing override-redirect while a window is mapped can leave it without either border, so the daemon unmaps it before clearing the flag and mapping it again. Tracking the query serial lets it recognise a fresh map even when the window manager maps the window first. The text doesn't explain how the second commit handles a missing work-area entry or why that approach was chosen.

5. What work area does the daemon use when the entry is missing? Has the second commit alone been tested on 4.3.21, including recovery when the desktop properties agree again? I'd also check that readers can distinguish the December 5 test results from those for the revised files and tell which patch, if any, to apply on 4.3.21.

6. I skimmed the review history, repeated results and details of how the patch files were assembled:

   - “After this trace both reviews voted to move `P4-01` (commit 1/2) to the threat-model folder as `08-MEDIUM` and to keep `P4-02` (commit 2/2) in `47-MEDIUM`.”
   - “The files didn't change.”
   - “The six files were replaced on 8 December 2026 to address `F1` from round 1 of the first code review.”
   - “The commit also takes the optional `F2` (the `attr_serial` threshold on the normal path of `handle_map()`) and `F4` (two comments back on their functions), and its message is reworded for `F3`.”
   - “The first review gave all six files code PASS in round 2; the second passed `6/6`.”
   - “New SHA-256 sums (`SHA256SUMS.txt`): `-main` `d8cc455b3c35…`, `-r43` `78a313541138…`, `-main-upstream` `fa109dc2d550…`, `-r43-upstream` `bdcc0544a833…`, `-main-v4320-stack` `1cb8ce3aaddf…`, `-r43-v4320-stack` `e17499186a13…`.”
   - “Upstream `qubes-gui-daemon` changed after the freshness check at 13:14 UTC on 5 December 2026.”
   - “On 5 December 2026, all other repositories in this stage were unchanged at 19:03, 19:40 and 20:28 UTC.”
   - “The script stops on any other conflict shape; there was none.”
   - “Same 16 hunks in the same functions.”
   - “Two hostile code reviews from different model families passed the 6 revised files (6–8 December 2026; lab-assisted, not live).”

7. Yes, if it were available. I'd want to see which results cover the revised patches and whether the remaining crash fix was tested independently. The only collapsed section shown here is “Review records”; the test results are already visible.
