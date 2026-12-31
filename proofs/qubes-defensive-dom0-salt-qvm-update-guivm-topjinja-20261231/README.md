# Dom0 Salt patch bundle: qvm modules, dom0 update, GuiVM pillars, management disposable

This bundle fixes six bugs in five Salt repositories that Qubes OS dom0 uses to manage qubes. Each patch set builds on the upstream default branch recorded in `trees.json`. Nothing here went upstream, and this bundle claims no security impact. All six bugs need the dom0 admin to run the state, so they are reliability and hardening bugs.

## What each patch set fixes

| Repository | Fix | Tests |
| --- | --- | --- |
| `qubes-mgmt-salt-dom0-qvm` | `qvm.template_install` put `--repoid` after `install`, so `qvm-template` rejected it and every Whonix template state failed. It also did not quote its arguments. | `tests/test_template_install.py` |
| `qubes-mgmt-salt-dom0-qvm` | `qvm.run` gave unquoted arguments to the shell of dom0. `qvm.kill`, `qvm.shutdown` and `qvm.remove` resumed a paused qube and then did nothing. `qvm.create` dropped `maxmem`. | `tests/test_run_shutdown_create.py` |
| `qubes-mgmt-salt-dom0-qvm` | `qvm.prefs` ignored `pci-strictreset`, never unassigned a device removed from `pcidevs`, and raised `ValueError` for ids like `00:14.0`. | `tests/test_prefs_pcidevs.py` |
| `qubes-mgmt-salt-base` | The `pci_devs` grain raised `IndexError` for a PCI device without interfaces. | `tests/test_pci_devs.py` |
| `qubes-mgmt-salt-dom0-update` | `update/dnf-cleancache` exited 0 on failure with output Salt does not read, so `update.qubes-dom0` went on with stale metadata. `pkg.refresh_db` ignored a failed cache expiry. | `tests/test_cleancache.py` |
| `qubes-mgmt-salt-dom0-virtual-machines` | `sys-gui-vnc` never got its pillar. The password hash from `/etc/shadow` was not quoted for YAML. An empty dom0 password set the hash of `123456`. `sys-gui-gpu.top` read the wrong template key. | `harnesses/test_virtual_machines_pillar.py` |
| `qubes-mgmt-salt` | The management disposable lost `nodegroups`, a dangling symlink in `_tops` broke the copy of `/srv`, the staging directory in `/tmp` was never removed, and a comment-only top file crashed `top.jinja`. | `tests/test_qubessalt.py`, `tests/test_top_jinja.py` |

Every repository has the fix commits first and the commits that only add tests last.

## Layout

- `patches/`: one directory per repository, with the patch files to apply in order with `git am`.
- `trees.json`: base commit, resulting tree and commit list for each repository.
- `harnesses/`: the test for the one repository that has no unit test directory.
- `verify.sh` and `verification.log`: the check and its output.
- `style-check.log`: the output of the style check on this file and on every commit message.

## Verification

`verify.sh` clones the upstream repositories, applies the patches, compares the resulting trees with `trees.json` and runs the tests twice. The first run has the fixes. The second run puts the files that the fix commits changed back to the base version, and every test set must fail there. Run it with `QUBES_REPOS_DIR` set to a directory that holds the upstream clones and `qubes-core-admin-client`. Salt does not need to be installed, the tests replace the few Salt parts they use.

`verification.log` shows all five repositories passing with the fixes and failing without them. The checks ran outside Qubes OS, and I did not try anything on a dom0. The Salt behavior for stateful scripts, `require` and the `load_yaml` tag rests on the documented Salt rules and on the test stand-ins.

## Left out

- `top.jinja` still merges the `match` directive of one top file into the states of another file that uses the same target. Salt and `topd.py` merge the same way, and one mapping cannot hold two match types for one target. The maintainers need to decide how to handle that.
- Pillar keys that only dom0 can see, the list mode of `qvm.devices` and the `groupmems` call in the default disposable state stay as they are. Other patch sets cover them.
- `qvm.prefs` does not check `test=True` before it assigns or unassigns a device. That is older behavior, and the new unassign step shares it.

Written with AI assistance: Gemini 4 Carbon found the bugs and Claude Sonnet 5.5 wrote the patches, tests and this file, and Gemini 4 Neon reviewed them, without hand checks.
