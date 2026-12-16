When the receiver refuses a symbolic link during a copy, it returns the target, which the sender reports as the link. In QubesOS/qubes-issues#10936, the error named a regular file that copied successfully:

    Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

The receiver now reports the link's path, like the other errors in that function. 

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I copied test trees from dom0 to a Fedora 44 qube with `qvm-copy-to-vm`. I tested qubes-utils-libs 4.3.19 in turn as shipped, patched and reverted. For an absolute link, only the patched build names the link instead of its target. All three exit with status 67. An allowed relative link copied in all three. The CI commands passed locally on this commit. I did not test a Debian receiver. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-linux-utils__157/README.md

</details>

<details><summary>Before: official qubes-utils-libs 4.3.19 in the receiving qube</summary>

`user/Desktop/Terminal.desktop` is an absolute link to the `.desktop` file, `bad/sub/link` points to `x\001y` and `ok/link` to `sub/f.txt`.

```
stock user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
stock user: exit status: 67
stock bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
stock ok: exit status: 0
```

</details>

<details><summary>After: 4.3.19 with this commit</summary>

```
fixed user: Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy
fixed user: exit status: 67
fixed bad: Forbidden character in file or link target. Name might look somewhat like "bad/sub/link"
fixed ok: exit status: 0
```

</details>

<details><summary>Reverted: 4.3.19 with this commit reverted</summary>

```
reverted user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
reverted user: exit status: 67
reverted bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
reverted ok: exit status: 0
```

</details>

<details><summary>CI test commands on this commit</summary>

```
$ python3 -m coverage run -m unittest discover -v imgconverter -p test.py
Ran 14 tests in 0.017s
OK
$ CFLAGS="--coverage -DCOVERAGE" LDFLAGS=--coverage make -C qrexec-lib check NO_REBUILD_TABLE=1
exit 0
$ gptfixer/test.sh
exit 0
```

</details>

Fixes QubesOS/qubes-issues#10936

Written with AI assistance: a person reported the bug, and an AI agent wrote the patch and this text and ran the tests on bare-metal Qubes OS, with nothing checked by hand.
