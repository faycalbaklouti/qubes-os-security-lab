Keep reading update progress after an infinite value

If a qube's update agent reports `inf` as progress, Qubes Update stops showing results for the rest of the update. On 4.3, that qube's row stays at its last progress with no result icon, but the dialog still reaches "Update finished". On `main`, the page stays at "Update in progress..." and Next stays disabled. A broken or hostile template can send such a value, and `qubes-vm-update` passes it on.

For infinity, `int()` raises `OverflowError` instead of `ValueError`. That ends the coroutine that reads `qubes-vm-update`'s stderr, so every later line is lost. This change catches `OverflowError` in the clause that already skips lines it can't parse. A range check or a clamp would also change finite values, and those don't stop the reader.

Related to QubesOS/qubes-core-admin-linux#250

<details><summary><strong>Testing and verification</strong></summary>

I ran the real `qubes-update-gui` on Qubes OS 4.3.2. Two throwaway templates reported progress values of 10, inf, 50, 100 and 25, 50, 75, 100. A package built from `main` doesn't install on 4.3, so I backported the change onto v4.3.26. With the official 4.3.26-1 package, the GUI logged an `OverflowError` and the first row stayed at 10%. With the patched package there was no traceback, and both rows got their result icon. An update with only finite values gave the same result with both packages. In the Fedora CI image, the new unit test fails without the fix, and the suite, pylint, mypy and black pass. I did not test a real update with network access. Proof: PROOF_URL

</details>

<details><summary>Official package, GUI log</summary>

```
Exception in thread Thread-2 (read_stderrs):
OverflowError: cannot convert float infinity to integer
```

</details>
