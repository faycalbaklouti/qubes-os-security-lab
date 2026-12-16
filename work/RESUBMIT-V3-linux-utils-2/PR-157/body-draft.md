Title: qrexec-lib: name the refused symlink, not its target [bug:low]

When the receiving qube refuses a symbolic link in a file copy, it sends back the link's target as the name of the failing file. The sender prints that name as the link itself. The error then points at a file that is not a link and was copied fine, as in QubesOS/qubes-issues#10936:

    Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy

This change sends the link's own path instead, as the other errors in that function already do. The same links are still refused, with the same exit status.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 and copied test trees from dom0 with `qvm-copy-to-vm` into a Fedora 44 qube. The qube ran three versions in turn: the official qubes-utils-libs 4.3.19, 4.3.19 with this commit, and 4.3.19 with the commit reverted. For an absolute link, the official and reverted builds name the target and this commit names the link, and all three exit with status 67. An allowed relative link still copies in all three, and the CI test commands pass on this commit. I did not test a Debian receiver. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

`user/Desktop/Terminal.desktop` is an absolute link to the `.desktop` file. `bad/sub/link` points to `x\001y`.

Official 4.3.19 (the reverted build prints the same):
```
stock user: Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy
stock user: exit status: 67
stock bad: Forbidden character in file or link target. Name might look somewhat like "x_y"
stock ok: exit status: 0
```
With this commit:
```
fixed user: Cannot verify that link at "user/Desktop/Terminal.desktop" would not be broken by copy
fixed user: exit status: 67
fixed bad: Forbidden character in file or link target. Name might look somewhat like "bad/sub/link"
fixed ok: exit status: 0
```

</details>
