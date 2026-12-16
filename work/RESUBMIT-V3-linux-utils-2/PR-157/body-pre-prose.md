When the receiving qube refuses a symbolic link in a file copy, it sends back the link's target as the name of the failing file. The sender prints that name as the link itself. The error then points at a file that is not a link and was copied fine, as in QubesOS/qubes-issues#10936:

    Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

With this commit the receiver sends the path of the link, as the other errors in that function already do. The same links are still refused, with the same exit status.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 and copied test trees from dom0 with `qvm-copy-to-vm` into a Fedora 44 qube. The qube ran three versions in turn: the official qubes-utils-libs 4.3.19, 4.3.19 with this commit, and 4.3.19 with the commit reverted. For an absolute link, the official and reverted builds name the target and this commit names the link, and all three exit with status 67. An allowed relative link still copies in all three, and the CI test commands, run locally, pass on this commit. I did not test a Debian receiver. Full logs: PROOF_URL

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
