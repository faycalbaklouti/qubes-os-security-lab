Qubes Update stops showing later results when a qube's update agent reports infinite progress. On 4.3, that qube's row stays at its last progress with no result icon, but the dialog still reaches "Update finished". On `main`, the page stays at "Update in progress..." with Next disabled. A broken or hostile template can send such a value, and `qubes-vm-update` passes it on.

Converting infinity to an integer raises an uncaught `OverflowError` in the progress handler. This stops the coroutine reading `qubes-vm-update`'s stderr, losing every later line. Catch `OverflowError` alongside other parse errors. A range check or clamp would also change finite values that don't stop the reader.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I ran `qubes-update-gui` with the official 4.3.26-1 package, the v4.3.26 backport, then the official package again. A package built from `main` doesn't install on 4.3. Two throwaway templates reported progress of `10, inf, 50, 100` and `25, 50, 75, 100`. With the official package the GUI logged an `OverflowError` and the first row stayed at 10% with no result icon; with the fix both rows got result icons. Updates with only finite values looked the same on all runs. In the repository's CI image the new test fails before the fix and passes after. Both commits pass the suite, pylint, mypy and black. I didn't test a real update with network access. Logs and screenshots: PROOF_URL

![Official 4.3.26: the row of the template that reported inf stays at 10% with no result icon](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/88d8dd683b876b136d93ceadfe52861ae9a84a72/proofs/QubesOS__qubes-desktop-linux-manager__363-r2/363-official-again-mixed.png)

![With the change: both rows have a result icon (the logout dialog came from another test session on the same screen)](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/88d8dd683b876b136d93ceadfe52861ae9a84a72/proofs/QubesOS__qubes-desktop-linux-manager__363-r2/363-patched-mixed.png)

</details>

<details><summary>Official package, GUI log</summary>

```
Exception in thread Thread-2 (read_stderrs):
OverflowError: cannot convert float infinity to integer
```

With the change the GUI logs no traceback.

</details>

Related to QubesOS/qubes-core-admin-linux#250

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
