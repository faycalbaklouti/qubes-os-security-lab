1. This is a guide to the C userspace patches for Qubes OS 4.3. It lists what each patch fixes, whether upstream has taken it, how it was tested and which files to apply to each branch.

2. Older versions of QubesDB leak dom0 stack data, and some windows can appear without their two-pixel border. The README also lists parsing, audio, clipboard and failure-handling bugs. Who encounters each bug and what they experience is mostly not stated.

3. The README identifies patches that upstream fixes have superseded and explains how to apply the remaining patches without duplicating changes. It links each patch to its test results and, where available, its upstream submission.

4. The patch sets differ between branches because upstream has already fixed some of the bugs. Older files remain available for older source trees and existing links. The reasons for the individual implementation choices are not stated.

5. I'd check that the `main` versions of `s6` and `pass2` really apply to `release4.3` at `v4.3.4`. I'd also ask where to find `11326e`, what to apply on GUI daemon `v4.3.19`, and whether `4/4 FAIL` to `0/4` means all four tests passed. I'd check which patches the live traces cover, since the component tests and live tests establish different things.

6. I would have skimmed these sentences:

   > Every patch was built with its component's real build system on Fedora 41 (`gcc 14.3.1` / `clang 19.1.7`, matching the Qubes 4.3 dom0) and Fedora 44 (`gcc 16.2.1` / `clang 22.1.8`, matching the Qubes 4.3 templates), under `-Wall -Wextra -Werror` with zero suppressed warnings.

   > The original bundled issues were narrowed.

   > Upstream pull request `#86` of `QubesOS/qubes-core-qubesdb` ("Zero-initialize struct qdb_hdr across client and daemon", the fix for `#11322`) was merged on 5 December 2026.

   > On 5 December 2026 `QubesOS/qubes-gui-daemon` merged its own fixes for `#11316` (`Merge branch 'border-bypass'`, `4d8c2519ec` on `main`, `v4.3.20` `0542143e1b` on `release4.3`) and 9 clipboard metadata and buffer commits (the `w2-5-05` area).

   > At that time `qubes-gui-daemon-4.3.20-1.fc41` was published in R4.3 `current-testing` and `security-testing`, while R4.3 `current` still shipped `4.3.18-1.fc41`.

   > 4.3.20 reached the R4.3 stable repositories on 16 December 2026.

7. There is no collapsed “Testing and verification” section. The “How patches were tested” table is already visible. I'd open the linked test logs and live traces for the patches I intended to apply, particularly to check whether the tested versions match my source tree.
