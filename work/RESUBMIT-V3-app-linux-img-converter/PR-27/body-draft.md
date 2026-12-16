Title: Don't move the image into a <file>-untrusted directory

Converting an image from the file manager can replace a file in another directory of the same qube. It happens when a directory named `<file>-untrusted`, or a symlink to one, already sits next to the image. Unpacking an archive that carries such a symlink is one way to get there. The action renames the image with `mv -f` before converting it, so mv moves the image into that directory. There it replaces any file of the same name. The conversion then fails, and the image is no longer where the user left it.

With `mv -fT`, a symlink named `<file>-untrusted` is replaced like any other file, and the conversion works. If the name is a real directory, mv fails and the image stays in place.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a Fedora 44 app qube, starting the action the way Thunar does: `/usr/lib/qubes/qvm-actions.sh img <file>`. With stock 1.2.19 and with a build of main, a `photo.png-untrusted` symlink to `~/Documents` caused the user's `~/Documents/photo.png` to be replaced by the unconverted image. With this branch, `~/Documents/photo.png` stayed unchanged and `photo.png` was converted, and with a real directory mv printed "cannot overwrite directory" and left the image in place. A normal conversion, re-conversion over an existing `-untrusted` file, and `qvm-convert-img` on a JPEG all still worked. I didn't check the zenity progress dialog, because it couldn't open the display from the test session. Full logs: PROOF_URL

</details>

<details><summary>Before (stock 1.2.19)</summary>

The action's exit=1 comes from zenity, which couldn't open the display. It shows up in every run.

```
[stock] case1 setup: ~/Documents/photo.png sha256=aab22543ac3a20bd (user's own file); archive image sha256=68895d4f31beaa5a; photo.png-untrusted -> /home/user/Documents
[stock] case1 exit=1 ~/Documents/photo.png sha256=68895d4f31beaa5a marker=1
[stock] case1 RESULT: user's ~/Documents/photo.png replaced by the unconverted image
[stock] case2 exit=1 a.png in place: no; inside a.png-untrusted/: 'a.png '
```

</details>

<details><summary>After (this branch)</summary>

```
[patched] case1 exit=1 ~/Documents/photo.png sha256=aab22543ac3a20bd marker=0
[patched] case1 RESULT: ~/Documents/photo.png unchanged
    mv: cannot overwrite directory '/home/user/Downloads/dir/a.png-untrusted' with non-directory '/home/user/Downloads/dir/a.png'
[patched] case2 exit=1 a.png in place: yes; inside a.png-untrusted/: ''
```

</details>
