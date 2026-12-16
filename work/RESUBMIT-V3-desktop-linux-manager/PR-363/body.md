Qubes Update stops showing later results when a qube's update agent reports infinite progress. On 4.3, that qube's row stays at its last progress with no result icon, but the dialog still reaches "Update finished". On `main`, the page stays at "Update in progress..." with Next disabled. A broken or hostile template can send infinity through `qubes-vm-update`.

Converting infinity to an integer raises an uncaught `OverflowError` in the progress handler. The coroutine reading the stderr of `qubes-vm-update` exits, losing every later line. Catch it alongside other parse errors. A range check or clamp would also change finite values that don't stop the reader.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I ran `qubes-update-gui` with the official 4.3.26-1 package, the change backported onto v4.3.26 (a package built from `main` doesn't install on 4.3), then the official package again. The official GUI logged `OverflowError`, and the template reporting `inf` stayed at 10% with no result icon. With the fix both rows got result icons, and updates with only finite values looked the same on all runs. In the CI image the new test fails before the fix and passes after, and both commits pass the suite, pylint, mypy and black. A real update with network access wasn't tested, and the logs and screenshots are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-desktop-linux-manager__363-r3/README.md

![Official 4.3.26: the row of the template that reported inf stays at 10% with no result icon](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/88d8dd683b876b136d93ceadfe52861ae9a84a72/proofs/QubesOS__qubes-desktop-linux-manager__363-r2/363-official-again-mixed.png)

![With the change: both rows have a result icon (the logout dialog came from another test session on the same screen)](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/88d8dd683b876b136d93ceadfe52861ae9a84a72/proofs/QubesOS__qubes-desktop-linux-manager__363-r2/363-patched-mixed.png)

</details>

<details><summary>Official package, GUI log</summary>

```
   test-template-inf makes the update agent report: 10.0 inf 50.0 100.0 <EOF>
   test-template-ok makes the update agent report: 25.0 50.0 75.0 100.0 <EOF>
   GUI log: Exception in thread Thread-2 (read_stderrs):
   GUI log: OverflowError: cannot convert float infinity to integer
```

With the change the GUI logs no traceback.

</details>

<details><summary>Unit test and CI</summary>

```
# fix commit alone, then with the test commit (run-tests.sh)
================ 446 passed, 1 skipped, 357 warnings in 49.08s =================
================ 447 passed, 1 skipped, 357 warnings in 47.54s =================
# the new test on main's code, on the branch, with the fix commit reverted
================ 1 failed, 447 deselected, 2 warnings in 0.43s =================
================ 1 passed, 447 deselected, 2 warnings in 0.36s =================
================ 1 failed, 447 deselected, 2 warnings in 0.38s =================
```

</details>

Related to QubesOS/qubes-core-admin-linux#250

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
