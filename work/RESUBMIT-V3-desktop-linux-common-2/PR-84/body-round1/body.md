When a qube's `menu-items` feature holds an entry with a "/", `qvm-appmenus --update` follows that path out of the qube's icons directory. For example, `thunar.desktop ../../<other qube>/apps.icons/org.mozilla.firefox.desktop` replaces the other qube's Firefox icon with a copy tinted in this qube's label colour. Only dom0 or a management qube can set the feature, so this is hardening.

`appicons_create()` now skips entries that contain "/". `appmenus_create()` already matches .desktop files by base name, so such an entry never got a menu entry, and icons and menu entries now agree. The second commit adds a test.

<details><summary><strong>Testing and verification</strong></summary>

I ran the repository's CI job on each commit. Main and the fix alone pass 22 tests, the test commit passes 23, and pylint gives 10.00/10 each time. The new test fails on main. On a Qubes OS 4.3.2 machine I installed dom0 packages built from main, then from this branch, then from main again. In each build I ran `qvm-appmenus --update --force` on a red qube whose `menu-items` pointed at a blue qube's Firefox icon. On main the blue qube's icon turned red, and with this branch it stayed blue. A normal `menu-items` list and an empty one gave the same icons and menu entries in every build. I didn't test release4.3 or the Debian packaging. Logs and screenshots: PROOF_URL

</details>

<details><summary>Decisive lines (run.log)</summary>

```
[main] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
[revision] blue qube's icon after: sha256 df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255) UNCHANGED
[main-again] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
```

</details>

Related to QubesOS/qubes-issues#11324

Written with AI assistance: an AI agent found the bug, wrote the patch, the test and this text, and ran all tests, with no manual check.
