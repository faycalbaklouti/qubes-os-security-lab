# Wave 37: app launchers, storage pools, backup restore and qube cloning

This wave audited application launch helpers, storage pool drivers, backup restoration, and qube cloning across three Qubes OS repositories. It found no bug that breaks a Qubes OS security boundary, so it publishes 27 tracker-only defensive commits in two proof bundles.

Each bug needs a local user or an administrator action, and the damage stays in that user's own qubes. Nothing here has been sent upstream.

## Bundle 1: app launch helpers in the Linux agent

Seven commits in `qubes-core-agent-linux`: four fixes and three test commits. Details are in the [bundle README](../../proofs/qubes-defensive-startapp-hashdispvm-xdg-qubesopen-20261231/README.md).

| Area | What broke | Fix |
|---|---|---|
| `qubes.StartApp` hash check | QubesDB returns bytes, the code compared them with text, so long app names never matched | Compare with the encoded app name |
| `qubes.StartApp` legacy entry | A disabled entry counted as enabled for short app names | Accept only the value 1 |
| D-Bus activatable apps | An app with a drop-in desktop file failed with a `TypeError` | Take the service name from the file name |
| `qubes-open` | A URL with `?`, `(` or `[` did not match in `pidwait`, so the disposable was destroyed early | Escape the pattern and pass `--` |

## Bundle 2: storage pools, backup restore and qube cloning

Twenty commits: ten in `qubes-core-admin` and ten in `qubes-core-admin-client`, each set with five fixes and five test commits. Details are in the [bundle README](../../proofs/qubes-defensive-storage-callback-backupv4-qvmpool-clone-20261231/README.md).

| Repository | What broke | Fix |
|---|---|---|
| `qubes-core-admin` | Reflink and file volumes accepted an import into a dirty volume, so stale data came back | Refuse the import, as the thin and ZFS volumes do |
| `qubes-core-admin` | File volumes listed revisions that could not be reverted | List no revisions |
| `qubes-core-admin` | A callback pool turned the setting `"False"` into true and dropped two settings | Read and save both settings |
| `qubes-core-admin` | A callback wrapper around a ZFS volume failed the type checks | Look through the wrapper first |
| `qubes-core-admin` | Cloning an unsaved thin volume copied nothing | Raise an error instead |
| `qubes-core-admin-client` | Restore read `"False"` as true and checked dependencies before exclusions | Convert with `qbool()` and check in a second pass |
| `qubes-core-admin-client` | Backup tools stripped trailing spaces from the passphrase file | Remove only the line ending |
| `qubes-core-admin-client` | `Pool.volumes` called methods that qubesd does not have | Return the volumes of the owning qubes |
| `qubes-core-admin-client` | `qvm-pool` returned 0 after failures and crashed on read-only options | Return the right exit code and allow writable options only |
| `qubes-core-admin-client` | `qvm-clone` with a new class passed the old template | Pick the template by the new class |

## Limits

The checks ran real scripts and modules against stand-ins for QubesDB, D-Bus and the storage backends. Nothing ran on a full Qubes OS installation.

<details><summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the bugs | Gemini 4 Neon |
| Patches, tests and docs | Claude Sonnet 5.5 |
| Review | Gemini 4 Carbon and Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and docs, and Carbon and Neon reviewed them, without hand checks.
