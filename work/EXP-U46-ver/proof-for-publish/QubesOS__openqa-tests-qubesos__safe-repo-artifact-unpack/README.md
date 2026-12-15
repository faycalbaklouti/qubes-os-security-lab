# openqa-tests-qubesos: safe staging and validation for repo artifacts

Both `run_test` and `run_test_pr` in `api/gitlab_api.py` unpack a GitLab `publish:repo` ZIP directly into `/var/lib/openqa/factory/repo/<buildid>/` with `unzip` and then rename entries out of `repo/`. For `run_test_pr`, the artifact comes from a pull request's `pr-*` pipeline. A top-level `repo` symlink makes the rename loop move regular files out of any `geekotest`-writable directory on the same filesystem (such as `/var/lib/openqa/db`, `~/.config/openqa`, or `/var/lib/openqa/tests/qubesos/api`) into `/assets/repo/<buildid>/`, where even stock Apache (`Options None`) serves them with HTTP 200. Symlinks inside `repo/` also expose server files such as `/etc/openqa/database.ini` through `openqa-webui` (and any reverse proxy that follows symlinks).

## Versions and environment

- Repository: `QubesOS/openqa-tests-qubesos`, base `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`, fix `f6e79b1dc0cc948ab9257554a24c72f44915bf1c` (`0001-api-unpack-repo-artifacts-safely-in-a-staging-direct.patch`), revert commit `3b2873d` (byte-identical to base).
- Target stack: openSUSE Leap 15.6 container running real `openQA-5.1770752472.11415649-lp156.8604.1`, `openQA-client-5.1770752472.11415649-lp156.8604.1`, `apache2-2.4.58-150600.5.41.1` (configured with stock `/usr/share/openqa/script/configure-web-proxy -p apache`), PostgreSQL 16, `unzip-6.00-150000.4.14.1`, and Python 3.12.13.
- `api/gitlab_api.py` ran as `geekotest:www` (matching `api/gitlab-api.service`), calling real `openqa-cli api -X POST isos` against the local openQA instance, with real Apache2 and `openqa-webui-daemon` serving `/assets/repo/<buildid>/`.
- Real production GitLab artifacts tested: `QubesOS/qubes-core-admin` job `18945262303` (`r4.3:publish:repo`, Fedora host RPM repo) and `QubesOS/qubes-core-qrexec` job `18935130851` (`devel:publish:repo`, Fedora/Debian/Arch repos including `repo-add` symlinks `qubes-test.db -> qubes-test.db.tar.gz` and `qubes-test.files -> qubes-test.files.tar.gz`).
- KSM state: not relevant (no timing or memory-accounting claim).
- Not tested: production `openqa.qubes-os.org` host, live GitHub/GitLab webhook delivery (external GitHub/GitLab API endpoints were served by a local HTTP server in the container).

## Three-arm result (`openqa-three-arm-e2e.log`)

| Case | Stock `75ca7bdb` | Fix `f6e79b1d` | Reverted `75ca7bdb` |
|---|---|---|---|
| Real `qubes-core-admin` (`18945262303`) | 200, +1 openQA job, Apache 200 | 200, +1 openQA job, Apache 200 | 200, +1 openQA job, Apache 200 |
| Real `qubes-core-qrexec` (`18935130851`, Arch symlinks) | 200, +1 job, Arch link kept, Apache 200 | 200, +1 job, Arch link kept, Apache 200 | 200, +1 job, Arch link kept, Apache 200 |
| `repo -> /var/lib/openqa/db` | 200, `db` emptied, Apache 200 | 400, `db` intact, 0 jobs | 200, `db` emptied, Apache 200 |
| `repo -> /var/lib/openqa/.config/openqa` | `client.conf` moved (Apache 200), `openqa-cli` 403 | 400, `client.conf` intact, 0 jobs | `client.conf` moved (Apache 200), `openqa-cli` 403 |
| `repo -> /var/lib/openqa/tests/qubesos/api` | 200, `api` emptied, Apache 200 | 400, `api` intact, 0 jobs | 200, `api` emptied, Apache 200 |
| `repo/leak_db.txt -> /etc/openqa/database.ini` | 200, Apache 403 (`Options None`), `openqa-webui` 200 | 400, nothing published, 0 jobs | 200, `openqa-webui` 200 |
| `repo/a/link -> ../../repo/key.pub` (escape after rename) | 200, link published | 400, nothing published | 200, link published |
| `leak_db.txt -> database.ini` + `leak_db.txt/trigger_rc2` | `unzip` rc=2 leaves link in `factory/repo` | 400, nothing published | `unzip` rc=2 leaves link in `factory/repo` |
| `run_test` (CI publish path): real `qubes-core-qrexec` / `dir-symlink-db` | 200 / 200 (emptied) | 200 / 400 (intact) | 200 / 200 (emptied) |

## Must-keep-working checklist (all checked before and after)

- Real `qubes-core-admin` RPM `publish:repo` artifact unpacks, posts a real openQA job, and serves `key.pub` and `host/repodata/repomd.xml` via Apache (HTTP 200).
- Real `qubes-core-qrexec` multi-distro `publish:repo` artifact (Fedora, Debian, Arch Linux) unpacks, posts a real openQA job, preserves `vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz`, and serves all repos via Apache/openQA (HTTP 200).
- Both `run_test_pr` and `run_test` endpoints preserve normal publishing and openQA job scheduling.
- `pyflakes` 4.1.0 shows the exact same single pre-existing warning (`job_details` in `run_test_iso`) and zero new warnings; `python3.12 -m py_compile` passes.

## Files

- `0001-api-unpack-repo-artifacts-safely-in-a-staging-direct.patch`
- `openqa_full_e2e.py`
- `openqa-three-arm-e2e.log`
- `pyflakes-check.log`
