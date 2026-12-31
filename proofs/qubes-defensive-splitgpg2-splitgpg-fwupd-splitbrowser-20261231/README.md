# Fixes for split-gpg2, split-gpg, qubes-fwupd and split-browser

An audit of seven Qubes OS packages reported twelve problems. I checked each one against the code, against the tools it runs with and against real data. Six of them contain a real bug, and this bundle fixes it, in some cases only part of what the audit claimed. Two of those six are two separate bugs each, so the bundle fixes eight bugs. The other six problems did not hold up, or have no effect that justifies a patch. The evidence for each is below.

The bundle has 13 commits in four repositories: 8 fixes and 5 tests. Every fix comes with tests, or with a harness where the repository has no way to test the changed code. They fail on the base commit and pass with the fix.

| Repository | Fixes | Test commits |
| --- | --- | --- |
| `qubes-app-linux-split-gpg2` | 2 | 2 |
| `qubes-app-linux-split-gpg` | 2 | 0 |
| `qubes-fwupd` | 3 | 3 |
| `qubes-app-split-browser` | 1 | 0 |

## What the fixes change

`qubes-app-linux-split-gpg2`:

- An empty `gnupghome` setting selects GnuPG's default home directory. It also wins over the per-client directories from `isolated_gnupghome_dirs`. The example config documents both rules. Before, split-gpg2 took the empty string as the directory and stopped with "Error in a config file, aborting".
- The subkey keyring is rebuilt when a key directory of the source keyring changes, not only when its home directory does. With keyboxd, adding or deleting a key leaves the home directory alone. A deleted secret subkey stayed in `qubes-auto-keyring`, the keyring that clients use.

`qubes-app-linux-split-gpg`:

- `gpg-client-wrapper` stops when it cannot open the file of `-o`. It used to run the client with the standard output of the caller, and the command succeeded.
- `-o -&N` with `--enable-special-filenames` now writes to file descriptor N, as gpg does. It created a file named `-&N` instead. GPGME uses this form for the plain text of a verified inline signature.

`qubes-fwupd` (patches 0013 to 0018 of `fwupd.spec.in`):

- Updating and downgrading no longer fail on a firmware version that Python's `packaging` rejects, such as `F907.14.10`. In the LVFS metadata, 11% of the releases have such a version. A hex version such as `0x2004b03` is read as one number. The new comparison orders all 14231 pairs of releases that `packaging` can compare the same way, and all 1273 hex pairs by number. The 13 remaining pairs of one component compare without an error.
- Updating Heads without a device option looks for the board `x230` on a ThinkPad X230. It looked for `thinkpad x230` and never found an update.
- Listing, updating and downgrading no longer fail with a `KeyError` on a release without a description. The LVFS has 56 such releases.

`qubes-app-split-browser`:

- The handler of Ctrl-Shift-S now passes `./*` instead of `*` to the move command. A download named `--` or `--ignore-symlinks` was read as an option. It was not copied, and the move deleted it. A symlink that came after `--ignore-symlinks` was not copied either, and the move deleted it too.

## Commits and trees

Every patch is authored by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and has no `Co-authored-by` trailer. The patches apply in order with `git am` to the base commit. The head tree is the tree after the last patch.

| Repository | Base commit | Head tree |
| --- | --- | --- |
| `qubes-app-linux-split-gpg2` | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | `a44f266bf36d64a1d40bbd0f5e956b83c563d3dd` |
| `qubes-app-linux-split-gpg` | `7cf73390709f547cfa5065d74b3c7849183d10ae` | `0f93eefa1b541ad00cfa48f8fb93f36909420451` |
| `qubes-fwupd` | `6029cc32f93ce0031c886dd0c4478e65bf4a2e24` | `caa73f1cf4482c982fa4ad9a5486094bc394e6cf` |
| `qubes-app-split-browser` | `3bf9c085c87d00513ada798bb54d894cf2250393` | `132b293709c22f20249e5b6ee445bded15ac90e5` |

| Repository | Patch | Kind | Subject | Commit | Tree |
| --- | --- | --- | --- | --- | --- |
| `qubes-app-linux-split-gpg2` | 1 | fix | Use GnuPG's default home for an empty gnupghome | `2be2e913dc9d` | `0b07f8bc4e56` |
| `qubes-app-linux-split-gpg2` | 2 | tests | tests: check an empty gnupghome option | `5f9e57fdb271` | `6076c166e201` |
| `qubes-app-linux-split-gpg2` | 3 | fix | Rebuild the subkey keyring when the key directories changed | `a42f50b8bc77` | `065731b87810` |
| `qubes-app-linux-split-gpg2` | 4 | tests | tests: check that key changes rebuild the subkey keyring | `abb6f3f3cacb` | `a44f266bf36d` |
| `qubes-app-linux-split-gpg` | 1 | fix | gpg-client-wrapper: stop when the output cannot be opened | `b7ece2878211` | `2f4ae90cbbbb` |
| `qubes-app-linux-split-gpg` | 2 | fix | gpg-client-wrapper: write -o -&N to file descriptor N | `c05e504fb85b` | `0f93eefa1b54` |
| `qubes-fwupd` | 1 | fix | Compare firmware versions without PEP 440 | `a7b874a355bd` | `babd08676e31` |
| `qubes-fwupd` | 2 | tests | tests: check firmware versions that are not PEP 440 | `6dbd8ffb802c` | `f168e2197b26` |
| `qubes-fwupd` | 3 | fix | Use the model of a ThinkPad for update-heads | `3ea18cc50b69` | `67740e701575` |
| `qubes-fwupd` | 4 | tests | tests: check the device model found for update-heads | `997a0cef6fab` | `fceeffceabbf` |
| `qubes-fwupd` | 5 | fix | Accept a release without a description | `fb2cdfb69223` | `647286a87894` |
| `qubes-fwupd` | 6 | tests | tests: check a release without a description | `de8b73aef7fc` | `caa73f1cf448` |
| `qubes-app-split-browser` | 1 | fix | split-browser-disp: Keep downloads named like options | `08557207ce65` | `132b293709c2` |

The full hashes are in `trees.json`. The `qubes-fwupd` repository keeps code only as patch files. Each of its commits adds one patch file and one `PatchN:` line in `fwupd.spec.in`. The same changes as ordinary commits on top of the fwupd 2.0.16 sources are under `inner_commits` in `trees.json`.

## Findings without a patch

### qubes-app-thunderbird

The claim was that "Send to VM" on an attachment in a window opened from an `.eml` file exports an attachment of the message open in the main window. Thunderbird's own code does not allow this. For the `.eml` window the first lookup returns nothing, so the add-on asks `mailTabs.getCurrent()`. That call returns the active tab of the most recently used window. It does so only if that tab is a mail tab, and returns `undefined` otherwise ([ext-mailTabs.js](https://hg.mozilla.org/releases/comm-esr128/file/f0aa8b24988b7f1bfe35a5ba76330c19f476f9fe/mail/components/extensions/parent/ext-mailTabs.js#l519), [ext-mail.js](https://hg.mozilla.org/releases/comm-esr128/file/f0aa8b24988b7f1bfe35a5ba76330c19f476f9fe/mail/components/extensions/parent/ext-mail.js#l364), [ext-messageDisplay.js](https://hg.mozilla.org/releases/comm-esr128/file/f0aa8b24988b7f1bfe35a5ba76330c19f476f9fe/mail/components/extensions/parent/ext-messageDisplay.js#l265), Thunderbird ESR 128). A click in a message window makes it the most recent window, so I read this as an error message and no export. The original proof used a stand-in whose `getCurrent()` always returned the main tab. I did not run a real Thunderbird.

### qubes-app-linux-split-gpg2

The audit also said that a `gnupghome` that starts with `~` aborts the server. It does: `load_config()` stops with "GnuPG home directory '~/vault-home' is not absolute!". The example config documents a full path for this option, so I left it.

The audit said as well that the agent placeholder script misses two setups: a `HOME` that ends in a slash, and a `GNUPGHOME` set in the client rc file. The script compares the home directory with the text `$HOME/.gnupg`, so it would miss both. Neither setup is documented, and I did not test either.

The `splitgpg2.tests` entry point in `setup.py` names a module that does not exist. Only dom0 loads that entry point group, and the VM package is not installed there.

### qubes-app-linux-split-gpg

The wrapper handles `-&N` as an input file only after `--`. Real gpg does the same and rejects it otherwise with "invalid option" ([harness](harnesses/evidence/gpg-special-filenames.sh)). GPGME puts `--` before its data arguments ([engine-gpg.c](https://github.com/gpg/gpgme/blob/gpgme-2.3.1/src/engine-gpg.c#L4085-L4109)).

The wrapper does not list the verbose flag among its short options, and the client does not accept that flag either. The option table in [src/gpg-common.h](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/src/gpg-common.h#L253) has no `-v` at this commit.

The profile script `qubes-gpg.sh` lets `/rw/config/gpg-split-domain` override the environment on purpose, and its comment says "Per-VM override". That is a design choice.

### qubes-fwupd

The LVFS metadata lists SHA-1 and then SHA-256 for the binary artifact of all 9791 releases. fwupd copies the checksums into its JSON in that order ([fu-release.c](https://github.com/fwupd/fwupd/blob/2.0.16/src/fu-release.c#L487-L494)), so the last checksum is the SHA-256 one.

The output crawler fails only on JSON values that fwupd never writes. The JSON of a device has strings, integers and non-empty arrays ([fwupd-device.c](https://github.com/fwupd/fwupd/blob/2.0.16/libfwupd/fwupd-device.c#L2936)).

The metadata refresh at the start of `main()` never runs, because `validate_dom0_dirs()` creates the directory that its condition tests. The help text of the tool and its Whonix page list `refresh` as a command that users run themselves. I could not find what a `Heads-heads` version should mean, so I did not guess.

### qubes-app-linux-img-converter and qubes-app-linux-pdf-converter

`zenity --progress --auto-close` exits with status 0 when its input closes, even at 0% ([zenity 3.44.0](https://github.com/GNOME/zenity/blob/3.44.0/src/progress.c#L246-L274), [zenity 4.0.0](https://github.com/GNOME/zenity/blob/4.0.0/src/progress.c#L264-L290)). So the dialogs of the two `.gnome` helpers close when the conversion ends, with or without `--progress`. `SAVED_FD_1` exists only under `qrexec-client-vm`. The wallpaper cases need an XFCE session without `last-image` properties, and I could not test one.

The `libtheora` encoder exits with 0 for a video narrower than 18 pixels. The FFmpeg decoder rejects such a stream because of `visible_width < 18` ([vp3.c](https://github.com/FFmpeg/FFmpeg/blob/n7.1/libavcodec/vp3.c#L2898-L2909), [harness](harnesses/evidence/ffmpeg-theora-width.sh)). The stream is not corrupt, and I did not test other decoders.

The trusted file is named with `with_suffix()`. Two files with the same name and different extensions get the same trusted name, for example `report.pdf` and `report.docx`. A later conversion replaces the earlier one, and with `--in-place` the original of the first file is gone. The archive step replaces an archived file of the same name in the same way. What should happen on a clash is a decision for the maintainers, so I did not change it. I could not test the KDE `%U` and `kde4` path.

### rustybird/qubes-app-split-browser

The process flood needs a compromised disposable qube and can only slow down the persistent qube. The login entry name is typed by the user.

## Testing and verification

<details><summary><strong>Testing and verification</strong></summary>

`verify.sh` ran on clones of the base commits, and `verification.log` is its output. It applies the patches with `git am` and compares every tree with `trees.json`. For each fix it runs the new tests or the harness on the tree before the fix, where exactly the expected cases must fail, and after it, where they must pass. It also runs `pylint` and `mypy --strict` on split-gpg2, `shellcheck` on the wrapper and the harnesses, `node --check` on `sb.js`, and the two scripts in `harnesses/evidence/` that need no network. It exits 0 only when every check gives the expected result.

I did not install the packages on a Qubes OS system, build them as RPM or DEB packages, or run a real Thunderbird, dom0 or desktop session. The split-gpg tests of the repository need a dom0, so `harnesses/qubes-app-linux-split-gpg/wrapper-output-fd.sh` runs the wrapper against a stub of `qubes-gpg-client`. It replaces only the path of the sourced `/etc/profile.d/qubes-gpg.sh`. The harness of split-browser runs the command of `sb.js` with `bash -c`, where `sb.js` uses `bash -lc`, and replaces `qvm-move-to-vm.kde` by a stand-in. The stand-in does what `qvm-copy-to-vm.gnome` and `qfile-agent` from qubes-core-agent-linux `b7b82087aaf3` do with their arguments: `qubes-fs-tree-check` reads all of them as paths and fails for a path that does not exist, `qfile-agent` reads `--` and `--ignore-symlinks` as options and then leaves out symlinks, and `rm -rf --` deletes the arguments after a successful copy. It does not model the transfer. The keyboxd cases of the split-gpg2 harness run real GnuPG and are skipped where GnuPG has no keyboxd.

Two failures exist on the base commits and are not caused by the patches. The `TC_Server` tests of split-gpg2 hang here, because `gpgconf --list-dirs -o/dev/stdout` prints nothing in this sandbox, so only `TC_Config` runs. `test_qubes_fwupd_heads.py` cannot be imported on Python 3.12 or newer because it imports `imp`, so the new Heads tests sit in `test_qubes_fwupdmgr.py`.

The numbers about the LVFS metadata come from `firmware.xml.xz` with SHA-256 `db6fb3da49271bceb58ffd8c0bbc63542c42037cd486aa0c5b25f3ec4a597cc9`, downloaded on 2026-12-31. `harnesses/evidence/lvfs-metadata.py` prints them. It downloads the metadata from fwupd.org, or reads a file given as its argument, and with `--loose-version-src` it compares `LooseVersion` with the other orders. `verify.sh` does not run it, because it needs the network. The metadata changes, and so do the numbers.

To run it, use `bash verify.sh` with `work/` next to this directory, or set `QUBES_REPOS_DIR` to a directory with checkouts of the repositories. Set `FWUPD_TARBALL` for a local `fwupd-2.0.16.tar.xz`.

</details>

<details><summary>qubes-app-linux-split-gpg2: before and after</summary>

```
    Ran 8 tests
    FAILED (errors=1)
ok: split-gpg2 before the fix, with the new test: fails in test_005_empty_gnupghome 
    Ran 8 tests
    OK
ok: split-gpg2 after the fix: passes
    Ran 9 tests
    FAILED (failures=2)
ok: split-gpg2 before the fix, with the new test: fails in test_006_rebuild_after_key_change 
    Ran 9 tests
    OK
ok: split-gpg2 after the fix: passes
ok: split-gpg2 keyring harness before the second fix: fails in keyboxd: a deleted secret subkey is gone after the next load;keyboxd: a new secret subkey is there after the next load;
ok: split-gpg2 keyring harness after the second fix: passes
ok: split-gpg2: pylint rates the package 10.00/10
ok: split-gpg2: mypy --strict: Success: no issues found in 5 source files
```

</details>

<details><summary>qubes-app-linux-split-gpg: before and after</summary>

```
ok: base, group unchanged: passes
ok: base, group exec-failure: fails in -o in a missing directory fails;-o in a missing directory prints no output;
ok: base, group special-output: fails in --output=-&5 creates no file;--output=-&5 writes to descriptor 5;-o -&5 creates no file;-o -&5 writes to descriptor 5;-o -&9 on a closed descriptor creates no file;-o -&9 on a closed descriptor fails;
ok: after patch 1 (stop when the output cannot be opened), group unchanged: passes
ok: after patch 1, group exec-failure: passes
ok: after patch 1, group special-output: fails in --output=-&5 creates no file;--output=-&5 writes to descriptor 5;-o -&5 creates no file;-o -&5 writes to descriptor 5;-o -&9 on a closed descriptor creates no file;-o -&9 on a closed descriptor fails;
ok: after patch 2 (write -o -&N to descriptor N), group all: passes
```

</details>

<details><summary>qubes-fwupd: before and after</summary>

```
    Ran 29 tests
    FAILED (errors=4, skipped=15)
ok: versions that are not PEP 440: before the fix, with the new tests: fails in test_parse_downgrades_non_pep440_version test_parse_parameters_non_pep440_version 
    Ran 29 tests
    OK (skipped=15)
ok: versions that are not PEP 440: after the fix: passes
    Ran 31 tests
    FAILED (failures=4, skipped=15)
ok: device model of a ThinkPad: before the fix, with the new tests: fails in test_get_hwid_device test_heads_update_detected_device 
    Ran 31 tests
    OK (skipped=15)
ok: device model of a ThinkPad: after the fix: passes
    Ran 33 tests
    FAILED (errors=2, skipped=15)
ok: release without a description: before the fix, with the new tests: fails in test_parse_downgrades_no_description test_parse_updates_info_no_description 
    Ran 33 tests
    OK (skipped=15)
ok: release without a description: after the fix: passes
    Ran 33 tests
    OK (skipped=15)
ok: all patches: the whole test module passes
```

</details>

<details><summary>qubes-app-split-browser: before and after</summary>

```
ok: split-browser before the fix: fails in end-of-options: -- is not copied;ignore-symlinks: --ignore-symlinks is not copied;ignore-symlinks: link is not copied;
ok: split-browser after the fix: passes
ok: sb.js: node --check
```

</details>

<details><summary>Evidence for the findings without a patch</summary>

```
ok: gpg: -&N needs -- as input, -o -&N writes to a descriptor
ok: ffmpeg: the encoder accepts any width, the decoder rejects widths below 18
```

</details>

<details><summary>Final result of verify.sh</summary>

```
ALL CHECKS PASSED
```

</details>

<details id="models-used"><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the problems | Gemini 4 Carbon |
| Checks of every finding, patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the problems, Claude Sonnet 5.5 wrote the patches, tests and this page, Gemini 4 Neon reviewed them, and none of it was checked by hand.
