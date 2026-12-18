1. This is an index of 15 patches from an audit of 38 Whonix and Kicksecure repositories. The main finding is an AppArmor escape through five PAM helpers. The rest concern optional tools, gateway behavior, builds, upgrades and packaging.

2. A confined process in a Whonix or Kicksecure qube can run commands outside its AppArmor profile through the five helpers. The other bugs affect users of particular tools or configurations and people building or upgrading the software. Some affected tools aren't used on Qubes.

3. The main patch confines the five PAM helpers. The other 14 patches address the individual bugs listed in the tables. Most rows describe the failure without saying how the patch fixes it.

4. Confining the helpers closes the escape because they currently run unconfined. Why the author chose a particular confinement policy, or the approaches used in the other patches, is not stated.

5. I'd check whether the new AppArmor rules still allow legitimate PAM operations and whether the tests cover all five helpers. I'd also ask which patches still apply to current upstream code, whether the alternative `kloak` fix supersedes ours, and where to find the individual before-and-after test logs.

6. I would have skimmed these sentences:

   - “See advisory 52 (`0` QSBs).”
   - “Both were open on 18 December 2026.”
   - “Advisory 52 keeps the current state.”
   - “Two model families each reported `15/15 PASS` in round 3.”
   - “The other 23 of 38 repositories audited `CLEAN`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no collapsed “Testing and verification” section. I read the visible “How they were tested” section. I'd open “Base commit, scope and changes per patch” to see what each test actually established, especially for the AppArmor fix, since none ran in a live Qubes VM.
