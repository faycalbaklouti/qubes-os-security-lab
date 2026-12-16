A "/" in `menu-items` can take `qvm-appmenus --update` outside the qube's icons directory. For example, `thunar.desktop ../../<other qube>/apps.icons/org.mozilla.firefox.desktop` replaces the other qube's Firefox icon with a copy tinted in this qube's label colour. Only dom0 or a management qube can set the feature, so this is hardening.

`appicons_create()` now skips entries with "/". `appmenus_create()` already matches .desktop files by base name.

<details><summary><strong>Testing and verification</strong></summary>

CI passes on main and both commits (22, 22 and 23 tests, pylint 10.00/10), and the new test fails on main. On Qubes OS 4.3.2 I installed dom0 packages from main, this branch and main again, and ran `qvm-appmenus --update --force` on a red qube whose `menu-items` pointed at a blue qube's Firefox icon. That icon turned red on main and stayed blue on this branch. Normal and empty `menu-items` lists gave identical icons and menu entries across builds. I didn't test release4.3 or the Debian packaging.

Logs and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-desktop-linux-common__84-revision/README.md

</details>

<details><summary>Decisive lines (run.log)</summary>

```
[main] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
[revision] blue qube's icon after: sha256 df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255) UNCHANGED
[main-again] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
```

</details>

Related to QubesOS/qubes-issues#11324

Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran the tests in the CI container and on a Qubes OS 4.3.2 machine, with no manual check.
