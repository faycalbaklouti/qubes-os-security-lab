# Defensive fixes for six Qubes OS components

This directory holds fixes for small bugs in six Qubes OS repositories. Each fix has its own commit, and each repository has separate test commits. For each repository the new tests fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| qubes-app-linux-split-gpg | `gpg-server` stops with "Invalid header size" when the 1028-byte command header arrives in more than one piece | Read the header in a loop, retry on `EINTR`, still reject a header that ends early |
| qubes-app-linux-split-gpg | A short or interrupted `write()` in `process_out()` drops the rest of a frame, so the other side reads data as a frame header | Write every frame completely with a small `write_all()` helper |
| qubes-app-linux-split-gpg | `gpg-client-wrapper` drops `--auto-key-locate local,wkd` but passes `--auto-key-locate=local,wkd` on, and the client rejects it | Handle the joined form the same way, including the error for other values |
| qubes-app-linux-usb-proxy | `find_by_bus_dev()` in `usb-export` uses `&&` where it needs `\|\|`, so a sysfs entry with only one of `busnum` and `devnum` ends the script. The error message prints unset variables | Use `\|\|`, quote the path, skip a device that vanishes during the read, print the numbers that were searched |
| qubes-app-linux-usb-proxy | `usb-reset` ends with a Python traceback when the device was unplugged or has no `DEVNAME` | Print a one-line error and exit with 1 |
| qubes-app-linux-input-proxy | `input-proxy-receiver` writes through a NULL pointer when the allocation of the device name fails | Check `calloc()` and refuse the device |
| qubes-app-linux-input-proxy | `qubes-input-trigger --event NAME` without `--action` prints a message and goes on | Exit with 1 after the message |
| qubes-core-agent-linux | `qvm-template-repo-query` rewrites only the first key path of a `gpgkey` line | Use the `g` flag of `sed` |
| qubes-core-agent-linux | The key file names of the wrapper are written without a check that they stay in the temporary keys directory | Resolve each name and refuse one outside the directory |
| qubes-core-agent-linux | With a non-English locale in the UpdateVM, the byte count of `dd` is not found after a failed download, and the script ends instead of resuming | Run `dd` with `LC_ALL=C` |
| qubes-core-agent-linux | `bind-dirs.sh` stops at a symlink into a directory that does not exist yet, so later entries are not bound | Use `realpath -m` |
| qubes-core-agent-linux | `qvm-actions.sh` prints "Not enough arguments provided. Aborting..." and goes on | Exit with 1 |
| qubes-builderv2 | `ContainerExecutor.run()` with podman fails with an `AttributeError` when no `environment` is passed | Treat a missing environment as empty |
| qubes-builderv2 | `verify-file` checks only the first of several `--pubkey-file` files, and leaves the temporary keyring behind when verification fails | Check every file and remove the keyring on exit |
| qubes-builderv2 | The error for a tag that points at another object prints an empty hash | Print the hash of that object |
| qubes-mgmt-salt | The scp mode of `ssh-wrapper` puts the target path in double quotes in a shell command, and an `assert` checks the arguments | Quote it with `shlex.quote()` and raise an error that names the arguments |

## Things to know before sending

- **Behaviour changes.** `qvm-template-repo-query` now exits with an error when a key file name leaves the keys directory. `ssh-wrapper` raises a `ValueError` for extra scp arguments, where it raised an assertion error. `usb-reset` still exits with 1 for a vanished device, but prints one line.
- **Not included.** The check of `gpgkey` paths in `qvm_template.py` in qubes-core-admin-client is not changed. The `qubes.USBDetach` script is not changed. A device that vanishes there already ends with an error message such as "Failed to unbind" or "Failed to reset".
- **qubes-core-agent-linux, tests.** The package installs every file in the agent's Python directory, so each new test module is listed in `rpm_spec/core-agent.spec.in` in its own test commit, above `test_xdg.py*`. Each module skips itself when the script it tests is missing. The three test commits add their line at the same place, so as separate pull requests the later ones need a trivial rebase.
- **Open pull requests.** The usb-proxy patches touch the two scripts in the USB qube and a new test file, so they do not overlap with pull request 65, which changes the dom0 extension and its tests. The agent patches apply on top of pull request 709 and, each on its own, on top of 724. The earlier agent patches and 709 apply together with this series without conflicts.
- **Earlier patches.** The TOFU trust model patch for qubes-app-linux-split-gpg applies together with this series. The fix hunks of qubes-builderv2 apply after the earlier builder patches. The new tests at the end of `tests/test_scripts.py` touch the same place as other tests that were added at the end of that file, so those need a trivial rebase.
- **Where the new tests live.** The split-gpg tests are in `tests/unit/`. The VM packages list only two test files from `tests/`, but `make -C tests install-vm` installs every test file there. A new file in that directory would break the package build. The input-proxy tests are part of the dom0 package. They skip themselves when the source tree is missing.
- **Not tested on a live system.** The tests run the real scripts and programs with stubs for the package manager, the downloader, the signature tools, sysfs and the container client. None of this ran inside a Qubes OS installation or with a real USB device.

## How it was checked

`verify.sh` creates two temporary worktrees per repository. "Before" is the base commit with only the test commits. "After" is the base commit with all commits. Every "before" run has to fail and every "after" run has to pass. The script also compares each resulting tree with `trees.json`. It builds split-gpg with `-Wall -Wextra -Werror` and runs the split-gpg server test again with AddressSanitizer and UBSan. It checks that `make -C tests install-vm` installs only the two existing split-gpg test files. It also checks that the input-proxy tests skip cleanly when run from an installed copy without the source tree. All scratch files, including the temporary files of the tests, are in one directory that the script removes, and it reports anything left behind. The last run exited with status 0, see `verification.log`.

```
REPOS_DIR=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools and the environment variables it reads.

Other results:

- The formatter check is clean for the changed Python in qubes-builderv2 and qubes-app-linux-usb-proxy. `mypy` reports one error in `qubesbuilder/component.py`, which the base commit has too.
- `shellcheck` reports four messages for the three agent scripts. The base commit has the same four.
- `style-check.log` has the mechanical checks of the patches. There are no failures. The warnings are explained at the end of that file.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Patches, tests, this page, all checks (first version and revision) | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the code, the shapes, the tests and the text (first version and revision) | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this page and ran every check, Gemini 4 Carbon reviewed the code, shapes, tests and text, and nothing was checked by hand.
