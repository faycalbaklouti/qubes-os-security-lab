# finding-03: `.qubesbuilder` absolute paths bypass the `..` check (host file copied into the fetch cage)

**Kind:** `bug:low`, hardening, `tracker-only (code analysis, no user report)`. No patch prepared.
**Component:** `QubesOS/qubes-builderv2` `12fc331b832e`: `common.deep_check()`, `plugins/fetch/__init__.py`.

`deep_check()` rejects `..` in every `.qubesbuilder` string, which shows the intent that `.qubesbuilder` must not name host paths outside the component. Absolute paths pass (`poc` in finding-02's `unit.log`), and `Path(source_dir) / '/abs/path'` yields `/abs/path`. Host-side uses:

- `download_git_archive()`: each `pubkeys` entry is copied from the host into the networked fetch cage (`local_source_dir / key_file`). An absolute entry copies any file the builder user can read into the cage.
- `download_file()`: `sha256` / `sha512` / `pubkeys` are passed to `verify-file`, which runs on the **host** (LocalExecutor). With `DEBUG=1`, `set -x` prints the `cat` of the checksum file into the build log.
- `git-basename` is not validated by `get_archive_name()`; with `force-fetch` the host `os.remove()`s `distfiles/<c>/<git-basename>.tar.gz`, absolute names included.

Why not security: `.qubesbuilder` comes from a signed tag of a trusted maintainer (or, in CI, from a PR on a throwaway runner VM). Such an author already controls the component's shipped code, and the extra reach is files readable by the builder user (no signing keys: those sit in split-gpg/vault qubes). Shell injection through unquoted `git-url`/`tag` in `download_git_archive()` runs **inside** the cage, so it crosses nothing (it would run on the host only with the opt-in `git-run-inplace`).

Suggested fix (untested): validate at the use sites that each file entry is a relative path whose resolved location stays inside `component.source_dir`.
