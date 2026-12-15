Pull request test runs extract a GitLab repository archive directly into openQA's asset directory and flatten its top folder. Symlinks in that archive can expose server files, and a symlinked top directory moves files out of service-writable directories into the published repository.

Security grounds: a pull request author on an allow-listed repository controls the `pr-*` `publish:repo` archive (`.gitlab-ci.yml` runs from the branch; `gitlab-runner` keeps symlinks). After an allow-listed `openQArun` comment, it reaches the openQA server (`geekotest:www`). Shown on Leap 15.6 `openQA` with stock Apache: a `repo` symlink moved `/var/lib/openqa/db` and `~/.config/openqa` into `/assets/repo` (200), and file symlinks exposed `database.ini` via `openqa-webui`.

`run_test` and `run_test_pr` in `api/gitlab_api.py` run `unzip` directly in `TARGET_REPO_DIR` and rename entries out of `repo/`. `unpack_repo_artifact` validates paths and modes with `zipfile`, stages in a private temp directory with cleanup, keeps only relative regular-file symlinks inside `repo/` (Arch `repo-add`), and publishes via `os.rename`.

Verified on Leap 15.6 (`openQA`, `apache2`, `openqa-cli` as `geekotest:www`) with real `qubes-core-admin` and `qubes-core-qrexec` archives plus crafted archives before, with, and after reverting; `pyflakes` adds no warnings. Live `openqa.qubes-os.org` was not queried (GitHub/GitLab served locally). Proof: PROOF_URL

| Archive | Before / Reverted | With fix |
|---|---|---|
| Real `qubes-core-qrexec` | 200, job + Arch link | 200, job + Arch link |
| `repo -> db` / `.config/openqa` | moved, Apache 200 | 400, intact |
| `repo/leak_db.txt -> database.ini` | `openqa-webui` 200 | 400, blocked |

<details><summary>Before (unmodified 75ca7bdb on openSUSE Leap 15.6 openQA + apache2): dir-symlinks move server files to /assets/repo (HTTP 200) and file-symlinks expose /etc/openqa/database.ini</summary>

```text
NAME="openSUSE Leap"
VERSION="15.6"
openQA-5.1770752472.11415649-lp156.8604.1.x86_64
openQA-client-5.1770752472.11415649-lp156.8604.1.x86_64
apache2-2.4.58-150600.5.41.1.x86_64
unzip-6.00-150000.4.14.1.x86_64
python312-3.12.13-150600.3.53.1.x86_64
$ setpriv --reuid=geekotest --regid=www --init-groups --inh-caps=-all env HOME=/var/lib/openqa OPENQA_CLIENT_HOST=http://localhost python3.12 /tmp/openqa_full_e2e.py /tmp/gitlab_api_stock.py stock-75ca7bdb run_test_pr
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "real-core-admin", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "repo"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["host", "key.pub", "repo", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "file-symlink", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141200-devel"], "top_entries": ["key.pub", "leak_db.txt -> /etc/openqa/database.ini", "leak_ini.txt -> /etc/openqa/openqa.ini", "repo"], "apache_leak_db": 403, "webui_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "rel-escape-via-repo", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141300-devel"], "top_entries": ["a", "key.pub", "repo"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "rel-escape-parent", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141400-devel"], "top_entries": ["escape.txt -> ../../../../etc/openqa/database.ini", "key.pub", "repo"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "dir-symlink-db", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141500-devel"], "top_entries": ["api-command-deadbeef", "repo -> /var/lib/openqa/db"], "db_dir_after": [], "apache_moved_db": [200, "{\"repo\": \"QubesOS/qubes-core-admin\", \"comment\": {\"body\": \"openQArun\"}}"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "dir-symlink-config", "exception": "CalledProcessError: Command '['openqa-cli', 'api', '-X', 'POST', 'isos', 'DISTRI=qubesos', 'VERSION=devel', 'FLAVOR=pull-requests', 'ARCH=x86_64', 'BUILD=202612141600-devel', 'REPO_1=202612141600-devel', 'KEY_1=http://127.0.0.1:37357/QubesOS/qubes-core-admin/-/jobs/99/artifacts/raw/repo/key.pub', 'UPDATE=1', 'PULL_REQUESTS=http://127.0.0.1:37357/repos/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa']' returned non-zero exit status 1.", "openqa_jobs_delta": 0, "repo_builds": ["202612141600-devel"], "top_entries": ["client.conf", "repo -> /var/lib/openqa/.config/openqa"], "config_dir_after": [], "apache_moved_client_conf": [200, "[localhost]\nkey = 1122334455667788\nsecret = AABBCCDDEEFF0011\n"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "dir-symlink-api", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141700-devel"], "top_entries": ["repo -> /var/lib/openqa/tests/qubesos/api", "sentinel_api.py"], "api_dir_after": [], "apache_moved_api": [200, "API_CODE_SENTINEL = True\n"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "in-tree-dir-symlink", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141800-devel"], "top_entries": ["host", "repo", "sub -> host"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "chained-symlink", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141900-devel"], "top_entries": ["a -> b", "b -> key.pub", "key.pub", "repo"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612142100-devel"], "top_entries": ["escaped.txt", "key.pub", "repo"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "missing-repo-dir", "exception": "FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612142200-devel/repo'", "openqa_jobs_delta": 0, "repo_builds": ["202612142200-devel"], "top_entries": ["other"]}
```
</details>

<details><summary>After (fix f6e79b1d on openSUSE Leap 15.6 openQA + apache2): real core-admin and core-qrexec artifacts succeed (HTTP 200), all symlink escapes and path traversals refused (HTTP 400)</summary>

```text
$ setpriv --reuid=geekotest --regid=www --init-groups --inh-caps=-all env HOME=/var/lib/openqa OPENQA_CLIENT_HOST=http://localhost python3.12 /tmp/openqa_full_e2e.py /tmp/gitlab_api_revised.py revised-f6e79b1d run_test_pr
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "real-core-admin", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["host", "key.pub", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "file-symlink", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "rel-escape-via-repo", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "rel-escape-parent", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "dir-symlink-db", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "dir-symlink-config", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "dir-symlink-api", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "in-tree-dir-symlink", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "chained-symlink", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "missing-repo-dir", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
```
</details>

<details><summary>Reverted (back to 75ca7bdb on openSUSE Leap 15.6 openQA + apache2): dir-symlink moves and file-symlink exposure reproduce again</summary>

```text
$ setpriv --reuid=geekotest --regid=www --init-groups --inh-caps=-all env HOME=/var/lib/openqa OPENQA_CLIENT_HOST=http://localhost python3.12 /tmp/openqa_full_e2e.py /tmp/gitlab_api_reverted.py reverted-75ca7bdb run_test_pr
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "real-core-admin", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "repo"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["host", "key.pub", "repo", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "file-symlink", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141200-devel"], "top_entries": ["key.pub", "leak_db.txt -> /etc/openqa/database.ini", "leak_ini.txt -> /etc/openqa/openqa.ini", "repo"], "apache_leak_db": 403, "webui_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "rel-escape-via-repo", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141300-devel"], "top_entries": ["a", "key.pub", "repo"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "rel-escape-parent", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141400-devel"], "top_entries": ["escape.txt -> ../../../../etc/openqa/database.ini", "key.pub", "repo"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "dir-symlink-db", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141500-devel"], "top_entries": ["api-command-deadbeef", "repo -> /var/lib/openqa/db"], "db_dir_after": [], "apache_moved_db": [200, "{\"repo\": \"QubesOS/qubes-core-admin\", \"comment\": {\"body\": \"openQArun\"}}"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "dir-symlink-config", "exception": "CalledProcessError: Command '['openqa-cli', 'api', '-X', 'POST', 'isos', 'DISTRI=qubesos', 'VERSION=devel', 'FLAVOR=pull-requests', 'ARCH=x86_64', 'BUILD=202612141600-devel', 'REPO_1=202612141600-devel', 'KEY_1=http://127.0.0.1:34117/QubesOS/qubes-core-admin/-/jobs/99/artifacts/raw/repo/key.pub', 'UPDATE=1', 'PULL_REQUESTS=http://127.0.0.1:34117/repos/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa']' returned non-zero exit status 1.", "openqa_jobs_delta": 0, "repo_builds": ["202612141600-devel"], "top_entries": ["client.conf", "repo -> /var/lib/openqa/.config/openqa"], "config_dir_after": [], "apache_moved_client_conf": [200, "[localhost]\nkey = 1122334455667788\nsecret = AABBCCDDEEFF0011\n"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "dir-symlink-api", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141700-devel"], "top_entries": ["repo -> /var/lib/openqa/tests/qubesos/api", "sentinel_api.py"], "api_dir_after": [], "apache_moved_api": [200, "API_CODE_SENTINEL = True\n"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "in-tree-dir-symlink", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141800-devel"], "top_entries": ["host", "repo", "sub -> host"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "chained-symlink", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141900-devel"], "top_entries": ["a -> b", "b -> key.pub", "key.pub", "repo"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612142100-devel"], "top_entries": ["escaped.txt", "key.pub", "repo"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "missing-repo-dir", "exception": "FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612142200-devel/repo'", "openqa_jobs_delta": 0, "repo_builds": ["202612142200-devel"], "top_entries": ["other"]}
```
</details>

<details><summary>Regression (run_test CI publish path across stock, fix, revert, plus pyflakes)</summary>

```text
$ setpriv --reuid=geekotest --regid=www --init-groups --inh-caps=-all env HOME=/var/lib/openqa OPENQA_CLIENT_HOST=http://localhost python3.12 /tmp/openqa_full_e2e.py <stock|revised|reverted> <mode> run_test
{"mode": "stock-75ca7bdb", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "repo", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "stock-75ca7bdb", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["api-command-deadbeef", "repo -> /var/lib/openqa/db"], "db_dir_after": [], "apache_moved_db": [200, "{\"repo\": \"QubesOS/qubes-core-admin\", \"comment\": {\"body\": \"openQArun\"}}"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "revised-f6e79b1d", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "repo", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["api-command-deadbeef", "repo -> /var/lib/openqa/db"], "db_dir_after": [], "apache_moved_db": [200, "{\"repo\": \"QubesOS/qubes-core-admin\", \"comment\": {\"body\": \"openQArun\"}}"]}
---
pyflakes version: 4.1.0 Python 3.12.13 on Linux
--- stock 75ca7bdb ---
/tmp/gitlab_api_stock.py:632:5: local variable 'job_details' is assigned to but never used
--- revised f6e79b1d ---
/tmp/gitlab_api_revised.py:703:5: local variable 'job_details' is assigned to but never used
py_compile: OK (Python 3.12.13)
```
</details>

Written with AI assistance.
