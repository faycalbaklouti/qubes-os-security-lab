1. This is a guide to the verified C userspace patches for Qubes OS 4.3. It tells maintainers which patches still apply, which upstream has replaced, and where to find the test results.

2. QubesDB leaked dom0 stack data in message headers, and some windows lacked their two-pixel security border. Upstream fixed both. Maintainers working on older trees still need to choose the right patches. The user impact of most remaining bugs isn't stated.

3. The README maps each patch to its upstream status, build and sanitizer results, and applicable branches. It gives separate instructions for QubesDB and the GUI daemon where upstream fixes changed which patches to apply.

4. Upstream already includes some fixes, so applying the original patches can fail or duplicate changes. The older files remain available for earlier source trees and existing links.

5. I'd check whether the `main` versions of `s6` and `pass2` actually apply to `release4.3` at `v4.3.4`. The final table mentions a separate `r43` version of `pass2`. I'd also check the GUI daemon patch order on 4.3.20 and which patches the live traces cover.

6. I would have skimmed these sentences:

   > Each patch used its component's build system on Fedora 41 (`gcc 14.3.1` / `clang 19.1.7`, matching the Qubes 4.3 dom0) and Fedora 44 (`gcc 16.2.1` / `clang 22.1.8`, matching the Qubes 4.3 templates), under `-Wall -Wextra -Werror` with zero suppressed warnings.

   > Upstream pull request `#86` of `QubesOS/qubes-core-qubesdb` ("Zero-initialize struct qdb_hdr across client and daemon", the fix for `#11322`) was merged on 5 December 2026.

   > On 5 December 2026 `QubesOS/qubes-gui-daemon` merged its own fixes for `#11316` (`Merge branch 'border-bypass'`, `4d8c2519ec` on `main`, `v4.3.20` `0542143e1b` on `release4.3`) and 9 clipboard metadata and buffer commits (the `w2-5-05` area).

   > R4.3 then shipped `qubes-gui-daemon-4.3.20-1.fc41` in `current-testing` and `security-testing`, and `4.3.18-1.fc41` in `current`.

   > 4.3.20 reached the R4.3 stable repositories on 16 December 2026.

7. There is no collapsed “Testing and verification” section. I'd read the visible “How patches were tested” table and open the logs for the patches I intended to apply, especially where the table reports only `FAIL -> PASS`.
