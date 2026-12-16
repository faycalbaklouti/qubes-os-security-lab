BLOCKING: none

NON-BLOCKING:
- Commit subject (W1, S8): `qvm-convert-img: don't move the image into a directory` names the unchanged command-line tool. The repository distinguishes its entry points ([#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23)), and `style-check` warns about the prefix. | Use `Treat the image backup path as a file`. The unprefixed imperative follows the repository guide, section 5.
- Commit body (S3, W7): `Use "mv -T", so a symlink of that name is replaced like a file. If it is a real directory` leaves the second sentence's `it` referring back past the symlink. | Use `With -T, mv replaces the symlink itself. If the destination is a directory, mv fails and leaves the image in place.`
- Scope and implementation | Keep the change in `qvm-convert-img.gnome:9`. Retain `-f`, the quoted operands and the existing `set -e` failure path. `-T` handles both cases without a separate directory check or another helper. Leave the uninstalled script, image library, packaging and changelog alone ([#23](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/23), [#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25), repository guide, sections 2–4).
- Verification | Keep the stock, patched and reverted package comparisons, including ordinary conversion and replacement of an existing backup. The filesystem results establish the rename behavior; the common exit status does not establish conversion success. Retain the Zenity limitation. A service integration test in this repository would repeat the placement problem in [#25](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/25).
- Proof page disclosure (D2.1, D6.12) | The supplied proof README lacks the per-step model list. Add it from the actual run records before publishing the proof. Keep verification, links and disclosure out of the commit message ([maintainer guidance](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338), D2.8).

CHOICE: Keep `mv -fT`. It preserves replacement of an existing backup file, replaces a directory symlink itself and refuses a real directory. A separate shell check would duplicate destination handling and introduce a gap between checking and moving.

VERDICT: ready after the non-blocking changes
