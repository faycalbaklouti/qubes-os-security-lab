# Defensive fixes for storage pools, backup restore and qube cloning

This directory has 10 patches for qubes-core-admin and 10 patches for qubes-core-admin-client. Nothing here has been sent upstream.

None of the bugs breaks a Qubes OS isolation boundary. Each needs an administrator action, and the damage stays in the qubes or the data of that administrator. So these are tracker-only fixes, not security advisories.

## What each patch fixes

### qubes-core-admin

| Patch | What breaks | Fix |
|---|---|---|
| 1 | `ReflinkVolume` and `FileVolume` accept an import into a dirty volume. A reflink volume then boots its stale dirty image, and the next stop overwrites the imported data with it. A file volume keeps its old copy-on-write file on top of the new image | Raise `StoragePoolException`, as `ThinVolume` and `ZFSVolume` do |
| 2 | `FileVolume` lists the old copy-on-write file as a revision, but reverting to it fails with `NotImplementedError`. `import_data_end(False)` raises `FileNotFoundError` when the import file is gone | List no revisions. Ignore a missing import file |
| 3 | `CallbackPool` turns the backend setting `"False"` for `ephemeral_volatile` into true. It also drops `revisions_to_keep` and `ephemeral_volatile` from `qubes.xml`, so `qvm-pool` fails with `KeyError` on them | Read both settings from the backend pool and write them to `qubes.xml` |
| 4 | A `CallbackVolume` around a ZFS volume fails the `isinstance` checks of `ZFSVolume`, so every qube on a template in such a pool raises in `is_outdated()` | Look through the wrapper first |
| 5 | `ThinVolume.import_volume()` silently copies nothing when the source is not saved on stop. Cloning an AppVM into a StandaloneVM then leaves an empty root volume | Raise `StoragePoolException` when only the destination is saved on stop |
| 6 to 10 | Tests for patches 1 to 5 | |

### qubes-core-admin-client

| Patch | What breaks | Fix |
|---|---|---|
| 1 | A restore reads `"False"` in `provides_network` and `template_for_dispvms` as true, so it accepts a plain qube as netvm or as template of a DispVM. An excluded netvm or template that comes later in `qubes.xml` is still accepted. A renamed device backend is assigned to the host qube with the old name. An excluded backend stops the restore with `KeyError` before any data is extracted | Convert both values with `qbool()`. Check dependencies in a second pass. Use the new name and log the failed assignment |
| 2 | `qvm-backup` and `qvm-backup-restore` strip trailing spaces from the passphrase file, while `getpass()` keeps them | Remove only the line ending |
| 3 | `Pool.volumes` returns volumes whose calls go to `admin.pool.volume` methods that qubesd does not have | Return the volume of the qube that owns each one |
| 4 | `qvm-pool` returns 0 after a failed legacy option. `qvm-pool set` crashes on an unknown pool and on read-only options such as `driver` | Return the legacy exit code. Allow only writable options |
| 5 | `qvm-clone` with a new class passes the old template to `admin.vm.Create`, which qubesd refuses for StandaloneVM and TemplateVM. A TemplateVM cloned into an AppVM gets the default template | Pick the template by the new class. Copy the root volume of an AppVM from its template |
| 6 to 10 | Tests for patches 1 to 5 | |

Two existing client tests changed with their fix, because they expected the old calls: `test_020_volumes` and `test_034_clone_class_change`.

## What is left alone

- `Pool.ephemeral_volatile` in the client, the broken-pool listing of `qvm-pool list`, and the failed-clone volume cleanup in qubes-core-admin have their own patches.
- The backup code keeps its handling of firewall and volume import errors, of `qubes.xml`, of tar parsing and of deferred disposable preload.
- Patch 5 of qubes-core-admin changes behaviour for a source that is not saved on stop. Before it returned quietly, now it raises. The client patch 5 copies from the template, so `qvm-clone` does not hit it.

## Limits of the checks

- **Stand-ins.** The tests use fake pools, fake qubes and a fake Admin API. The ZFS test runs without ZFS, and the LVM test without LVM.
- **No Qubes OS run.** Nothing ran in a Qubes OS installation, on a loop device or on real LVM and ZFS pools.
- **Skipped tests.** Some tests of the touched modules fail on a plain build host, because they need loop devices or LVM. They fail the same way without the patches, and `verify.sh` counts only new failures.
- **User id.** The client tests run with a faked user id, because they look up a local user when run as root.

## How it was checked

`verify.sh` clones both repositories and applies the patches to the recorded base commits. It compares the trees with `trees.json` and reverts the patches to prove that the base trees come back.

Then it applies only the test patches to a second clone of each base commit. Exactly the tests in `harnesses/` must fail there. On the patched trees no test may fail that passes on the base, and every new test must pass.

It also runs `black` and `pylint` on the changed files. The output is in `verification.log`. The file `style-check.log` holds the mechanical checks of the commit messages and of this page.

```
QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh
```

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the bugs | Gemini 4 Carbon |
| Patches, tests, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the patches and of this page | Gemini 4 Neon |

Gemini 4 Neon writes none of the patches or text.

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Sonnet 5.5 wrote the patches, and Gemini 4 Neon reviewed them, without hand checks.
