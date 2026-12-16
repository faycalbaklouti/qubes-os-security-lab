A "/" in `menu-items` can take `qvm-appmenus --update` outside the qube's icons directory. For example, `thunar.desktop ../../<other qube>/apps.icons/org.mozilla.firefox.desktop` replaces the other qube's Firefox icon with a copy tinted in this qube's label colour. Only dom0 or a management qube can set the feature, so this is hardening.

`appicons_create()` now skips entries with "/". `appmenus_create()` already matches .desktop files by base name.

[collapsed: Testing and verification]

[collapsed: Decisive lines (run.log)]

Related to QubesOS/qubes-issues#11324

Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran the tests in the CI container and on a Qubes OS 4.3.2 machine, with no manual check.
