1. This is an index of 20 patch series from the December 3 audit of Qubes OS, Whonix and Kicksecure. It explains which bugs they address, which fixes reached upstream, and where to find the patches and verification records.

2. Qubes users can inadvertently leave PCI devices attached to dom0 or restore expired network access by saving Qube Settings. A split-ssh client can disrupt the shared agent for other clients. The Heads updater also bypassed Tor, but that fix has already reached the R4.3 stable repositories.

3. The page groups patches by advisory, records their upstream status as of December 18, and documents testing, rebases, patch dependencies and checksum verification.

4. Grouping by advisory lets readers connect each patch to its findings. The separate upstream table distinguishes fixes users can already obtain from patches that remain local, including ones that would break existing configurations.

5. I'd check that the 20 series account for all 15 repositories, that the regression results correspond to the downloadable patches after rebasing, and that the listed dependencies still apply in order. I'd also ask whether the split-ssh compatibility problem warrants a warning beside the download itself.

6. I would have skimmed these sentences:

   > Two model families found problems.

   > The fixes were verified again.

   > All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` here and in `../saturation/s4-dom0-wm-gui/`) were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`.

   > Their trees and `git patch-id` didn't change.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

   > Written with AI assistance.

7. There is no “Testing and verification” fold. I'd open “Target branch, code change and test counts of each patch” because the visible testing summary doesn't tell me what each series actually exercised. I'd open “Review records” if I needed to check which problems the reviewers found and how they were resolved.
