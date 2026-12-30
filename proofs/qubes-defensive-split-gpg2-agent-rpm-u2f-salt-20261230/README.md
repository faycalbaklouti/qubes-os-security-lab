# Defensive fixes for six Qubes OS components

This directory holds fixes for small bugs in six Qubes OS repositories. Each fix has its own commit and each repository has separate test commits. For each repository the new tests fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| qubes-app-linux-split-gpg2 | With `allow_keygen = yes`, keys that a client generated are deleted the next time the source keyring directory changes | Keep the subkey keyring once it exists when `allow_keygen` is on |
| qubes-core-agent-linux | `qubes.GetImageRGBA` sends all frames of a multi-frame image but announces the size of the first | Convert frame 0 only |
| qubes-core-agent-linux | `setup-ip` fails when the secondary DNS server is empty | Pass the secondary server on only when it is set |
| qubes-core-agent-linux | `qvm-connect-tcp` listens on all addresses and passes an empty target when the VM name is left out | Bind to 127.0.0.1 and use `@default` |
| qubes-core-agent-linux | `tar2qfile` skips V7 regular files, treats `vm1` as a prefix of `vm10/...` and skips data after directories with a size | Handle NUL typeflag, match whole path components, ignore the size of types without data |
| qubes-rpm-oxide | `rpmgetsigheadersize` leaves out the padding of the signature header and panics on bad files | Round up to 8 bytes, return errors |
| qubes-rpm-oxide | The length of `RPMTAG_PAYLOADDIGESTALT` is not checked, and the tag is accepted without a payload digest or its algorithm | Require the length of the payload digest, and reject the tag when the digest or the algorithm is missing |
| qubes-app-linux-pdf-converter | A failing page leaves tasks running and raises AttributeError, pdfinfo output in another encoding fails, a second `run()` appends the resolution twice | Cancel all tasks, decode leniently, set the service argument |
| qubes-app-u2f | CTAP2 responses use the wrong command, and a key that does not hold the first credential of an allow list breaks sign-in | Use the command of the request, send CTAP2 errors as one byte, try the next credential only after a qrexec failure or `NO_CREDENTIALS` |
| qubes-mgmt-salt-dom0-qvm | Detaching a device fails, `qvm.service default` is ignored, duplicate names skip entries, `template_installed` reports a tuple as the comment of a successful install and no comment for a missing template | Use `DeviceAssignment.new()`, fix the spelling, one de-duplication helper, fix the two comments |

## Things to know before sending

- **qubes-core-agent-linux, GetImageRGBA.** Open PR 724 rewrites the same script and already adds an EXIT trap that removes the temporary files, so this series does not add a second trap. The frame selector touches two lines that PR 724 also changes, so whichever lands second needs a rebase of those two lines. PR 592 changes `network/setup-ip` near the DNS code, which needs a small rebase too.
- **qubes-core-agent-linux, tests.** The package installs every file in the agent's Python directory, so each new test module is listed in the spec file, in its own test commit, above `test_xdg.py*`. Each module skips itself when the script it tests is missing, as the existing GetImageRGBA test does. The four test commits add their line at the same place, so as separate pull requests the later ones need a trivial rebase.
- **qubes-app-u2f.** Open PRs 42 and 43 already contain the CBOR response command fix and rewrite `handle_fido2_get_assertion`. This patch conflicts with both and mostly repeats them, so it should be held back unless they are closed. The first commit only gives a test stub an `is_ok` attribute, so that every commit passes on its own.
- **qubes-app-u2f, assertions.** After a qrexec failure or `NO_CREDENTIALS` the handler tries the next credential. Any other CTAP2 error, such as `PIN_REQUIRED`, is returned at once, so a later credential cannot replace it or use up PIN retries.
- **qubes-app-linux-split-gpg2.** With `allow_keygen` on, the server no longer rebuilds the subkey keyring when the source keyring changes. It still creates the keyring once. Open PR 43 and the earlier escape_D patch both apply on top of this change.
- **qvm-connect-tcp.** A user who relied on the old listen address on all interfaces now has to forward the port some other way.
- **Earlier patches.** The earlier published patches for `qubes-app-u2f` and `qubes-app-linux-split-gpg2` apply cleanly on top of this series.

## How it was checked

`verify.sh` creates two temporary worktrees per repository. "Before" is the base commit with only the test commits. "After" is the base commit with all commits. Every "before" run has to fail and every "after" run has to pass. The script also compares each resulting tree with `trees.json` and runs the linters on the final trees. All scratch files, including the temporary files of the tests, are in one directory that the script removes, and it reports anything left behind. The last run exited with status 0, see `verification.log`.

```
REPOS_DIR=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools and the environment variables it reads. The tar2qfile test builds with ASan and UBSan and needs the qfile library header from qubes-utils-devel. The qubes-rpm-oxide tests need the librpm development files and cargo.

Other results in `verification.log`:

- The type checker and pylint are clean for qubes-app-linux-split-gpg2. The formatter check is clean for qubes-rpm-oxide.
- Shellcheck is clean for the three shell scripts of qubes-core-agent-linux.
- Pylint reports one message each for qubes-app-linux-pdf-converter and qubes-app-u2f. Both are already there on the base commits.
- Some failures exist without these patches and are outside `verify.sh`. Two systemd notify tests fail in qubes-app-u2f on the base commit too. One unreadable-directory test fails in qubes-app-linux-pdf-converter when run as root.
- The qubes-rpm-oxide base commit does not build with a current compiler, because it forbids deprecated functions. The script therefore caps lints at warnings for both runs.

Not done: nobody installed and ran these changes on a Qubes OS system. The tests use stubs for qrexec, Salt, qubesadmin and the key hardware.

## Files

| File | Content |
|---|---|
| `01a-*.patch` to `06b-*.patch` | One commit each. `a` is a fix, `b` is a test, and `05a-0` is a test that comes first. Apply in name order with `git am` |
| `trees.json` | Base commit, base tree, and the commit and tree after each patch |
| `verify.sh`, `verification.log` | The check script and its output |
| `style-check-r2.log` | Output of the repository style checks and a note for each warning |

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Review of the patches and of this text, in a different model family | Gemini 4 Carbon |
| Patches, tests and this text, including the fixes after the review | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this text, Gemini 4 Carbon found the bugs and reviewed them, and `verify.sh` checked every claim.
