1. This README documents how Trace 43 tested the Qubes GUI daemon 4.3.20 on Qubes OS 4.3.2. It covers the QSB-128 fix, a window-border workaround and a window work area check, with links to the recorded evidence and instructions for reproducing the tests.

2. Not stated. The text identifies the three findings by reference but doesn't explain what users would see or which users are affected. It says Part C has no security impact.

3. The README documents the test harness, its prerequisites, how the configuration reaches `qubes-guid`, and where the laboratory setup differs from a normal installation. No change to the daemon itself is described.

4. The harness controls when `qubes-guid` starts and lets the guest helpers communicate directly with it. A separate X server keeps Part C from changing the live desktop. The text doesn't explain why the tests used an unpacked RPM rather than an installed update.

5. I'd ask what constitutes a pass for each check, what the `0/1264 -> 1264/1264` measurement counts, and whether all three checks can be reproduced from published files. The 4.3.18 patch is explicitly unpublished. I'd also check the evidence behind the claim that the patched QubesDB daemon didn't affect the measurements.

6. I would have skimmed these sentences:

   > The code is `common_guid_args()` in `qubesadmin/tools/qvm_start_daemon.py`, in `qubes-core-admin-client-4.3.36-1.fc41`.

   > `'r'` is left out of `optstring` (`xside.c` line 4282 in upstream `v4.3.20`), and the official signed `4.3.18` and `4.3.20` binaries reject both `-o` and `-r` as invalid options (`qubes-guid: invalid option -- 'o'` / `invalid option -- 'r'`).

   > It also stopped `xfce4-screensaver` and turned off X11 DPMS blanking on `:0`.

   > In Trace 43, `qvm-shutdown --wait` completed in ~21s.

   > It was restored to the stock symlink `../bin/qubesdb-daemon` at `04:31 UTC`.

7. There is no “Testing and verification” section to open. I'd open the linked trace to find the expected and observed results for each check, since the README explains the setup more clearly than the outcomes.
