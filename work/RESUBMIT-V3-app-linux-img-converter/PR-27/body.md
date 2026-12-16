Converting an image from the file manager can replace a file in another directory of the same qube. It happens when a directory named `<file>-untrusted`, or a symlink to one, already sits next to the image. An unpacked archive can supply the symlink. Before conversion, `mv -f` moves the image into that directory instead of renaming it, replacing any file of the same name. Conversion then fails, leaving the image in that directory.

`mv -fT` replaces the symlink itself, so conversion succeeds. For a real directory, `mv` fails and the image stays in place.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I ran Thunar's command in a Fedora 44 app qube: `/usr/lib/qubes/qvm-actions.sh img <file>`. On stock 1.2.19 and a build of `main`, a `photo.png-untrusted` symlink to `~/Documents` made the unconverted image overwrite the user's `~/Documents/photo.png`. With this branch, `~/Documents/photo.png` stayed unchanged and `photo.png` was converted, and with a real directory mv printed "cannot overwrite directory" and left the image in place. A normal conversion, re-conversion over an existing `-untrusted` file, and `qvm-convert-img` on a JPEG all still worked. I couldn't check the zenity progress dialog because the test session had no display access. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir-v3/README.md

</details>

<details><summary>Before (stock 1.2.19)</summary>

Every action returned exit=1 because zenity couldn't open the display.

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

<details><summary>Normal use (this branch)</summary>

```
[patched] reg-normal exit=1 pic.png: PNG image data, 8 x 8 marker=0; pic.png-untrusted marker=1
[patched] reg-reconvert exit=1 pic.png: PNG image data, 8 x 8; pic.png-untrusted: PNG image data
[patched] reg-cli exit=0 cli-out.png: PNG image data, 8 x 8
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no checks by hand.
