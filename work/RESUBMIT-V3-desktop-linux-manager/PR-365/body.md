A text copy from Global Config or the updater can paste an old image: after a qube copied an image, the next paste into another qube sends that image instead of the text. This happens with the image clipboard from `main`. Both buttons use a helper that replaces the text but keeps the old metadata. qubes-guid uses it to choose between text and image. Released 4.3 only copies text.

The helper now writes dom0 text metadata using qui-clipboard's existing writer, moved to `gtk_utils` for both to share. Deleting the metadata would also fix the paste, but qubes-guid uses its timestamp to discard replies to older copy requests.

qui-clipboard now reads the record instead of guessing from file sizes. A dom0 copy of 65,000 bytes or more no longer shows "size exceeded". This overlaps #361 in qui-clipboard but merges without conflict.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with qubes-gui-daemon and qubes-gui-agent built from `main`, in dom0 and two throwaway qubes. A dom0 package built from `main` doesn't install on 4.3, so I backported the `gtk_utils` part onto `v4.3.26`, copied an image in one qube and pressed Global Config's copy button. The other qube received the image with official 4.3.26-1 and the text with the fix, and text copies between qubes, a second dom0 copy and qui-clipboard's notification still worked. I didn't test the updater's button, copies of 65,000 bytes or more, or qui-clipboard's own copy and clear live, but in the CI image those two wrote byte-identical records before and after the move. The new test fails without the fix, both commits pass the suite, pylint, mypy and black. Screenshots and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-desktop-linux-manager__365-r2/README.md

</details>

<details><summary>Paste into the other qube: official package, the change, official again</summary>

```
######## stock
     DST clipboard now: IMAGE 400x300 targets=image/png
######## rv3bp365
     DST clipboard now: TEXT 'Brand: GIGABYTE\nModel: MX33-BS1-V1\n\nCPU: Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz\n' targets=STRING,UTF8_STRING
######## stock-again
     DST clipboard now: IMAGE 400x300 targets=image/png
```

</details>

<details><summary>Unit test and CI</summary>

```
# fix commit alone, then with the test commit (run-tests.sh)
================ 446 passed, 1 skipped, 357 warnings in 47.17s =================
================ 447 passed, 1 skipped, 357 warnings in 48.30s =================
# the new test on the code of main (a copy that creates the missing path constant), on the branch, with the fix commit reverted
================= 1 failed, 447 deselected, 1 warning in 0.30s =================
================= 1 passed, 447 deselected, 1 warning in 0.27s =================
================= 1 failed, 447 deselected, 1 warning in 0.28s =================
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.
