# FACTS: QubesOS/qubes-app-linux-img-converter#27 (bug:low, no security claim)

Title: Don't move the image into a <file>-untrusted directory [bug:low]

## Symptom (visible)
Converting an image from the file manager ("Convert in disposable qube", Thunar through qvm-actions.sh, or the Nautilus extension) can replace a file in another directory of the same qube. This happens when a directory, or a symlink to a directory, named `<file>-untrusted` already sits next to the image, for example after unpacking an archive that carries such a symlink. The unconverted image is moved into that directory and replaces a file of the same name there. The conversion then fails, and the image is gone from where the user had it.

## Cause (visible)
Before converting, `qvm-convert-img.gnome` renames the image with `mv -f "$1" "$1-untrusted"`. When the target is a directory (or a symlink to one), mv moves the file into it instead of renaming it.

## Change (visible)
Use `mv -fT`. A symlink named `<file>-untrusted` is then replaced like any file, and the conversion works. If it is a real directory, mv fails and the image stays where it was. One changed line.

## Why this design (only if a maintainer asks; probably not needed visibly)
`-T` is the standard coreutils option for "treat the destination as a normal file"; no extra check or helper. It doesn't claim to prevent every overwrite: an existing regular file `<file>-untrusted` is still replaced, as before (that's the re-conversion case and expected).

## Testing and verification (bold fold, 3-5 sentences)
- Ran on Qubes OS 4.3.2 on bare metal, in a throwaway Fedora 44 app qube, conversion in the default disposable.
- Three packages: stock qubes-img-converter 1.2.19 from the Qubes repository, a package built from this branch, and a package built from main (fix reverted). Each passed `rpm -V` before its run.
- Action started as Thunar starts it: `/usr/lib/qubes/qvm-actions.sh img <file>`.
- Stock and reverted: with `photo.png-untrusted -> ~/Documents`, the user's `~/Documents/photo.png` was replaced by the unconverted image. With a real directory `a.png-untrusted`, `a.png` was moved into it.
- This branch: `~/Documents/photo.png` unchanged and `photo.png` converted; with a real directory, mv prints "cannot overwrite directory" and `a.png` stays in place.
- Normal use in all arms: normal conversion, re-conversion over an existing `-untrusted` file, and `qvm-convert-img` on a JPEG all converted.
- Not checked: the zenity progress dialog. It couldn't open the display from the test session, so the dialog wasn't shown in any arm.
- Proof link: PROOF_URL

## Decisive lines (one plain fold per run)
Before (stock 1.2.19), command `/usr/lib/qubes/qvm-actions.sh img ~/Downloads/holiday/photo.png`:
```
[stock] case1 setup: ~/Documents/photo.png sha256=aab22543ac3a20bd (user's own file); archive image sha256=68895d4f31beaa5a; photo.png-untrusted -> /home/user/Documents
[stock] case1 exit=1 ~/Documents/photo.png sha256=68895d4f31beaa5a marker=1
[stock] case1 RESULT: user's ~/Documents/photo.png replaced by the unconverted image
[stock] case2 exit=1 a.png in place: no; inside a.png-untrusted/: 'a.png '
```
After (this branch):
```
[patched] case1 exit=1 ~/Documents/photo.png sha256=aab22543ac3a20bd marker=0
[patched] case1 RESULT: ~/Documents/photo.png unchanged
    mv: cannot overwrite directory '/home/user/Downloads/dir/a.png-untrusted' with non-directory '/home/user/Downloads/dir/a.png'
[patched] case2 exit=1 a.png in place: yes; inside a.png-untrusted/: ''
```
Reverted (main):
```
[reverted] case1 RESULT: user's ~/Documents/photo.png replaced by the unconverted image
[reverted] case2 exit=1 a.png in place: no; inside a.png-untrusted/: 'a.png '
```
Regression (this branch):
```
[patched] reg-normal exit=1 pic.png: PNG image data, 8 x 8 marker=0; pic.png-untrusted marker=1
[patched] reg-reconvert exit=1 pic.png: PNG image data, 8 x 8; pic.png-untrusted: PNG image data
[patched] reg-cli exit=0 cli-out.png: PNG image data, 8 x 8
```
(exit=1 of the action in every arm comes from zenity, which couldn't open the display; say this in one clause if the fold shows exit codes, or leave the exit codes out.)

## Limits
No issue reported by a user; no issue reference. No security claim: all in the same qube, needs the user to unpack a crafted archive and run the action.

## Trailer (added by the lane, not the writer)
Written with AI assistance: <added by the lane>.
