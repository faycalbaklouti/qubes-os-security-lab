# Defensive patches for the policy editor, Global Config, Qubes Manager and desktop helpers

This bundle fixes six groups of bugs in four Qubes OS desktop repositories. The patches are ready for a review, but nothing was sent upstream. They are plain `git format-patch` files on top of the base commits in `trees.json`.

None of the bugs is a security issue by the standard of the Qubes threat model. Each one fails closed or loses a setting the user made, so they are filed as bugs. Two of them are hardening. The saved backup profile is no longer readable by every local user. A file name that starts with a dash is no longer taken for an option by the PDF converter wrappers.

## What each patch fixes

| Group | Repository | What was wrong | Patches |
|---|---|---|---|
| 01 | qubes-desktop-linux-manager | The policy editor refused valid three-field rules in files from `include/`, refused indented `!include` lines, accepted unknown `!include*` directives and offered file names that qrexec rejects. The conflict list in Global Config sorted files by name, so a rule included from `30-user.policy` was never shown as overriding `50-config-*`. | `0001` to `0003` |
| 02 | qubes-desktop-linux-manager | The disposables page offered named disposables as targets, saved them as `@dispvm:name` (which qrexec denies) and dropped valid `target=name` rules on the next save. | `0004`, `0005` |
| 03 | qubes-desktop-linux-manager | Unchecking one device category unchecked its siblings. A block moved to another qube on a second save left its devices denied on the first one. A `\|` in a `.desktop` comment crashed the new qube window. | `0006` to `0008` |
| 04 | qubes-manager | An expired temporary full access rule was shown as active and came back when other firewall rules were saved. The `/32` and `/128` prefix was never hidden. | `0001`, `0002` |
| 05 | qubes-manager | The backup profile with the passphrase was readable by everyone. A saved directory was applied to dom0 when the saved destination qube was not running. The progress label lost its `text()` method. The dom0 warning stayed visible in the restore window. | `0003` to `0005` |
| 06 | qubes-app-linux-pdf-converter | File names were passed to the converter without `--`. An invalid OCR language in the settings made every conversion fail. The OCR arguments were read from a file that could already be gone. | `0001` to `0004` |
| 06 | qubes-desktop-linux-i3-settings-qubes | `qubes-i3-sensible-terminal` took any window title that contains `_QUBES_VMNAME(STRING)` for the qube name. `qubes-i3status.py` crashed on a failed qubesd connection and on a non-ASCII SSID. | `0001`, `0002` |

Fix commits and test commits are separate. A test commit that comes before a fix only keeps an existing test working and passes on the base commit.

## What is not covered

These parts of the same findings are left out on purpose.

- Deleting several selected firewall rules in `qubesmanager/settings.py` removes the wrong rows, and the search boxes there do not escape regular expressions. Both are in `settings.py`, which is covered by earlier work.
- Changing only the duration of an active temporary full access is still ignored. The fix needs the old duration, which the model does not keep.
- `Rule.__eq__` with a string and `DstPorts(65536)` are in qubes-core-admin-client, and the policy listing in qubes-core-qrexec returns file stems. Both are outside this bundle. The Global Config fix works around the listing.
- A five-field rule in an `include/` file that is loaded by `!include-service` is still accepted by the editor, as the editor cannot know how the file is included. qrexec rejects it when the file is saved.
- Deselecting every application in the new qube window still keeps the template defaults.
- The missing `qubes.GpgImportKey` policy of Split-GPG is a packaging question for qubes-app-linux-split-gpg.
- The Nautilus extension still passes a directory with `--pdf`, because both converters expand a directory to its PDF files only.

## How to check

`verify.sh` needs the base checkouts and a few Python packages, see its header.

```
QUBES_REPOS_DIR=/path/to/qubes-repos QUBES_PYDEPS=/path/to/pydeps ./verify.sh
```

For each repository it applies the patches to a clean clone of the base commit and compares the tree with `trees.json`. It runs the tests of the base commit, every commit of the series on its own, and the new tests with the fixes taken out. The last run must fail. `harnesses/` holds small checks for the shell scripts and the Nautilus extension, which have no test suite. They fail on the base commit and pass on the patched tree. `verification.log` is the output of one run.

All checks ran in a container without a Qubes OS system, with stand-in objects for qubesd. The windows were not clicked through on a live Qubes OS system, and the packages were not built. Twenty-two tests of qubes-manager in `test_qube_manager.py` fail on the base commit in this environment and are unrelated. Nobody has reviewed the patches by hand, and the review by a second model is still open.

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote and ran everything in this bundle, and Gemini 4 Neon has not reviewed the patches yet.
