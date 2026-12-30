# Defensive patches for seven Qubes OS components

Nine small patches fix bugs in the split credential tools, the U2F proxy, the dom0 admin daemon and storage code, the firmware update tool and the dom0 updater. Every new test fails on the base and passes with the fix. `verify.sh` reruns all of it.

Nothing here was sent to the upstream projects. The patches stay in this tracker until a maintainer asks for them. None of the nine bugs crosses a Qubes OS isolation boundary, and each one fails closed, breaks one request, or needs an opt-in feature or admin rights.

| # | Component | Base | What changes | Reach |
|---|---|---|---|---|
| 1 | `qubes-app-u2f` | `c3e581b080c4` | `qctap-proxy` answers a short, failed, incomplete or oversized reply from `sys-usb` instead of raising | One request times out in the browser. Needs a misbehaving or unusual `sys-usb` |
| 2a | `qubes-app-linux-split-gpg2` | `c72f19ce425e` | `escape_D()` writes `%0D` and `%0A` so `unescape_D()` accepts its own output | A client that sends lowercase escapes was disconnected |
| 2b | `qubes-app-linux-split-gpg` | `7cf73390709f` | The option filter refuses the `tofu` and `tofu+pgp` trust models | A client no longer creates `tofu.db` in the vault. Matters only to a vault that uses TOFU |
| 2c | `qubes-app-linux-split-ssh` | `b7082e9c22cf` | `split-ssh enroll` copies `<key>.ssh-add-option` and creates the agent directory as 0700 | A key enrolled with `-c` was loaded without the confirmation. Run by hand in the vault |
| 3a | `qubes-core-admin` | `8e45f31d198d` | `is_preload_outdated()` reads `ephemeral-storage` the way a start does | `main` only. Needs the feature on a template |
| 3b | `qubes-core-admin` | `8e45f31d198d` | A `private-changes` volume on `xvde` is not listed as an attached block device | `main` only. Needs a disposable with `ephemeral-storage` |
| 3c | `qubes-core-admin` | `8e45f31d198d` | `import_volume()` snapshots only inside one volume group | Needs two volume groups with a thin pool of the same name |
| 4a | `qubes-fwupd` | `6029cc32f93c` | `qubes-fwupdmgr` checks the output of `fwupdmgr refresh` and does not swallow tty read errors | Opt-in tool |
| 4b | `qubes-core-admin-linux` | `3cddca7df6b8` | `transfer_agent()` removes its archive directory in dom0 | Every update run left one directory in `/tmp` of dom0 |

## 1. U2F proxy (`qubes-app-u2f`)

`qctap-proxy` parses replies from `sys-usb`, which is less trusted than the client qube. Four replies made it raise inside the request task, so the browser waited for its own timeout. The patch handles each one.

- `ApduResponseWrapper.from_bytes()` answers a reply of fewer than two bytes with the "use not satisfied" status instead of failing in `struct.unpack`.
- `handle_fido2_get_info()` strips the PIN protocols only from a reply that is not a CTAP error. A one-byte error reply used to raise `TypeError`.
- `_modify_info()` uses `pop(0x06, None)`, so a `GetInfo` without that field no longer raises `KeyError`.
- `write_ctaphid_response()` sends the CTAPHID invalid length error for data above `MAX_MSG_SIZE` instead of failing an `assert`.

The same function had a second flaw, the one an earlier audit report called a stale cache. `_modify_info()` replaced the parsed data but kept the original bytes, and `to_bytes()` sends those bytes. The browser therefore still saw the PIN protocols that the function removes. The patch also clears the cached bytes, and the test decodes what is sent.

Files: `01a-qubes-app-u2f-malformed-key-qube-responses.patch`, `01b-qubes-app-u2f-malformed-response-tests.patch`

## 2. Split credentials

### `qubes-app-linux-split-gpg2`

`escape_D()` wrote `%0d` and `%0a`. `unescape_D()` accepts only uppercase hex, as GnuPG writes it. The patch changes the two literals in `escape_D()` to uppercase. The open pull request `qubes-app-linux-split-gpg2#43` touches other hunks and still applies on top (checked by `PR_CHECK=1 ./verify.sh`).

Files: `02a-1-qubes-app-linux-split-gpg2-escape-d-uppercase.patch`, `02b-1-qubes-app-linux-split-gpg2-escape-d-tests.patch`

### `qubes-app-linux-split-gpg`

`gpg-server` passed `--trust-model=tofu` to `gpg`, which then created `tofu.db` in the keyring of the vault on behalf of the calling qube. `parse_options()` now refuses any trust model that starts with `tofu`, ignoring case, as `gpg` compares the name. The same function runs in `qubes-gpg-client`, so the client refuses it too, before it connects. The default `pgp` model is untouched.

`check_split_gpg_tofu.py` runs the built `gpg-server` against a real `gpg` and looks for `tofu.db`. The integration test in `tests/splitgpg/tests.py` needs a Qubes test machine and was only compiled here.

Files: `02a-2-qubes-app-linux-split-gpg-reject-tofu-trust-model.patch`, `02b-2-qubes-app-linux-split-gpg-reject-tofu-tests.patch`, `check_split_gpg_tofu.py`

### `qubes-app-linux-split-ssh`

`split-ssh enroll` copied the key into `~/.ssh/identities.d/<agent>/` and left `<key>.ssh-add-option` behind, so a key enrolled with `-c` (ask before each use) was loaded without it. It also created the directory with the mode of the umask. The patch copies the option file and creates the agent directory with `install -d -m 0700`. The open pull request `qubes-app-linux-split-ssh#3` rewrites the loading code and still applies on top.

`check_split_ssh_enroll.sh` runs `split-ssh enroll` in a private mount namespace with a real `ssh-agent`, and asks the agent to sign. Before the fix it signs without asking.

Files: `02a-3-qubes-app-linux-split-ssh-enroll-options-and-mode.patch`, `02b-3-qubes-app-linux-split-ssh-enroll-tests.patch`, `check_split_ssh_enroll.sh`

## 3. Dom0 admin daemon (`qubes-core-admin`)

These three commits touch `dispvm.py`, `block.py` and `lvm.py` and their tests. They share no file with the separate patches for `CustomPersist`, `VMConfig` and `preload-dispvm-delay` in the same repository.

### Preloads and `ephemeral-storage`

`_update_ephemeral_storage()` reads the feature from the disposable, its disposable template and that one's template. `is_preload_outdated()` read it from the disposable template only. With the feature on the template, an old preload without the layout was kept, and one that a start had converted was judged outdated on every request. Both now use `features.check_with_template()`.

Files: `03a-1-qubes-core-admin-preload-ephemeral-storage-lookup.patch`, `03b-1-qubes-core-admin-preload-ephemeral-storage-test.patch`

### `private-changes` on `xvde`

`templates/libvirt/xen.xml` attaches the `private-changes` volume as `xvde`, which `SYSTEM_DISKS` lacks. `qvm-block` therefore listed it as a device attached by the user. `xvde` is now a system disk when the qube has a `private-changes` volume, and stays an ordinary device otherwise.

Files: `03a-2-qubes-core-admin-private-changes-not-attached.patch`, `03b-2-qubes-core-admin-private-changes-test.patch`

### `import_volume()` across volume groups

`ThinVolume.import_volume()` took the snapshot path when only the thin pool name matched. `lvcreate` cannot snapshot across volume groups, so the import failed. It now also requires the same `volume_group`. A second test keeps the same-pool snapshot path working.

Files: `03a-3-qubes-core-admin-lvm-import-volume-group.patch`, `03b-3-qubes-core-admin-lvm-import-volume-test.patch`

## 4. Firmware updates and the dom0 updater

### `qubes-fwupd`

The repository holds only patches on top of the signed fwupd release, so the fix is a new package patch, `0013`, with its tests in `0014`. Both are listed in `fwupd.spec.in`. The two `.patch` files of this directory are the commits that add them.

`refresh_metadata()` tested `not output != "Successfully refreshed metadata manually"`, which raises only when the output is exactly the success message. It now raises when the output differs, and runs `fwupdmgr` with `LC_ALL=C` because the message is translated. `_get_dom0_updates()` ended its read loop on any `OSError`. Only `EIO` means that `fwupdmgr` exited, so other errors are raised now.

Files: `04a-1-qubes-fwupd-refresh-check-and-read-errors.patch`, `04b-1-qubes-fwupd-refresh-and-read-error-tests.patch`

### `qubes-core-admin-linux`

`transfer_agent()` made a directory with `mkdtemp()` and never removed it. It now uses `tempfile.TemporaryDirectory()`, which also cleans up when the transfer fails. The shape check counts 42 changed lines because the body moved one level in. `git diff -w` shows 2.

Files: `04a-2-qubes-core-admin-linux-transfer-agent-archive-dir.patch`, `04b-2-qubes-core-admin-linux-transfer-agent-test.patch`

<details><summary><strong>Testing and verification</strong></summary>

`verify.sh` applies the patches of this directory to scratch worktrees at the pinned bases of `trees.json`, and runs every check before and after. The trees it builds match `trees.json`. The full output is in `verification.log`. The script exits 0 only when every run ended as expected, and it did (36 of 36).

| # | Before the fix | After the fix |
|---|---|---|
| 1 | 8 of 46 tests of the touched modules fail | 46 of 46 pass. Pylint and mypy show nothing new |
| 2a | `ValueError: Invalid percent escape (non Hex)` | The 28 tests of the package pass. `pylint` 10.00 and `mypy --strict` are clean |
| 2b | `gpg-server` exits 0 and creates `tofu.db` for 3 of 3 TOFU names | Exits 1, no `tofu.db`. The `pgp` model still works |
| 2c | Directory 0755, option file missing, agent signs without asking | Directory 0700, option file copied, agent refuses to sign |
| 3 | 3 of 4 new tests fail. The same-pool test passes on both sides | 4 of 4 pass, and 107 tests of the touched modules. `black -l80` clean, `pylint` 10.00 |
| 4a | Both new tests error out | Both pass, 29 tests of `contrib/qubes` ran, 15 skipped as they need Qubes OS |
| 4b | 3 of 3 variants leave the directory | 10 of 10 pass, 48 tests of `vmupdate`. `black -l80` clean, `pylint` 10.00 |

Normal use still works. The same-pool snapshot test, the `pgp` trust model run, the unchanged parts of every touched test module and the open pull requests above pass before and after.

Not tested here:

- Nothing ran on Xen or on a Qubes OS system. No qrexec call, no `sys-usb`, no real security key, no dom0, no LVM volume group and no `fwupdmgr` were used. Items 1, 3 and 4 run the real code with mocks at those edges.
- Item 2a was not run against a live `gpg-agent`. Item 2b and the shell check of 2c use a real `gpg` and a real `ssh-agent`.
- The integration tests added for items 2b and 2c need a Qubes test machine and were only compiled or linted.
- The fix of item 4a makes a check active that never fired. If `fwupdmgr refresh` prints more than the success line on a real system, `refresh_metadata()` now raises. The existing tests expect exactly that line.
- On the base, 2 tests of `qubes-app-u2f` (`test_systemd_notify`) fail and pylint rates 9.99. The patch adds neither. `mypy` reports one finding each on the base of `qubes-core-admin` and `qubes-core-admin-linux`, and the patches add none.
- The style check of this page warns about sentences with several code names. They list the functions, files and options that the patches change, and plain words would hide which ones.
- The shape check warns that the new core-admin tests share setup lines with their neighbours, and about the 42 lines of item 4b. `style-check.log` has the output.

<details><summary>Decisive lines</summary>

```
FAILED qubesctap/tests/test_protocol.py::test_apdu_response_wrapper_too_short[\x00-Register]   (item 1 base)
46 passed   (item 1 after)

ValueError: Invalid percent escape (non Hex)   (item 2a base)
trust model tofu     server exit 0, tofu.db created: True  -> WRONG   (item 2b base)
trust model tofu     server exit 1, tofu.db created: False -> ok      (item 2b after)

FAIL: key directory mode is 755, want 700   (item 2c base)
FAIL: the agent signed without confirmation   (item 2c base)
ok: the agent refuses to sign without confirmation   (item 2c after)

3 failed, 1 passed   (item 3 base)
4 passed   (item 3 after)

KeyError: 'env'   (item 4a base)
UnboundLocalError: cannot access local variable 'new_data' where it is not associated with a value   (item 4a base)
Ran 29 tests ... OK (skipped=15)   (item 4a after)

3 failed, 7 passed   (item 4b base)
10 passed   (item 4b after)
```

</details>

</details>

## Behavior changes to know about

- `qubes-gpg-client` and `gpg-server` refuse `--trust-model` values that start with `tofu`.
- `escape_D()` output uses uppercase hex. Readers that follow the Assuan protocol accept both cases.
- `qubes-fwupdmgr refresh` fails when `fwupdmgr` prints anything but the success line.
- `xvde` of a qube with a `private-changes` volume no longer shows up in `qvm-block`.

## Left out

The same reports name defects that these patches do not fix:

- `split-ssh enroll` still copies where its usage text says "moves", leaves the original key in place, does not copy `<key>.pub`, fails with an unset parameter when the key argument is missing, and leaves `~/.ssh/identities.d` itself at the mode of the umask. `install -d -m 0700` only sets the mode of the last directory.
- `DispVM.__init__()` still reads `ephemeral-storage` from the disposable template only, and a change on a template does not refresh the preloads of its disposable templates.
- `ThinVolume._remove_revisions()` has an assertion that compares a bare revision id with a volume group qualified name and can never fire.
- `qubes-fwupd`: the shallow `filecmp.cmp()` call and the missing timestamp check of the experimental Heads update. The report itself found that the first is harmless in practice.
- `qubes-core-admin-linux`: the partition regex of `zvol_is_qubes_volume` for partitions from 10 up.

## Apply

```
git am 01a-*.patch 01b-*.patch                                 # in qubes-app-u2f at c3e581b080c4
git am 02a-1-*.patch 02b-1-*.patch                             # in qubes-app-linux-split-gpg2 at c72f19ce425e
git am 02a-2-*.patch 02b-2-*.patch                             # in qubes-app-linux-split-gpg at 7cf73390709f
git am 02a-3-*.patch 02b-3-*.patch                             # in qubes-app-linux-split-ssh at b7082e9c22cf
git am 03a-1-*.patch 03b-1-*.patch 03a-2-*.patch 03b-2-*.patch 03a-3-*.patch 03b-3-*.patch   # in qubes-core-admin at 8e45f31d198d
git am 04a-1-*.patch 04b-1-*.patch                             # in qubes-fwupd at 6029cc32f93c
git am 04a-2-*.patch 04b-2-*.patch                             # in qubes-core-admin-linux at 3cddca7df6b8
```

The commits are unsigned and carry no `Signed-off-by`. A person has to review them, sign them and decide where they go.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems and the first test programs | Gemini 4 Carbon for the split credential tools, Gemini 4 Neon after a fallback from GPT 6.3 Astra for the dom0 and firmware tools, in an earlier audit |
| Reading the code, writing the patches, tests and check scripts, running the checks | Claude Sonnet 5.5 |
| Commit messages and this page | Claude Sonnet 5.5 |
| Review of the patches, the tests and `verify.sh` | Gemini 4 Carbon, another model family than the one that wrote them |

No person has reviewed these patches yet.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote and checked everything here, Gemini 4 Carbon reviewed the patches, the tests and `verify.sh`, and no person has reviewed it yet.
