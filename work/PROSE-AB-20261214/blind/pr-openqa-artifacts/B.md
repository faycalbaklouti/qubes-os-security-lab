TITLE: api: unpack repo artifacts safely in a staging directory [sec:low]

An `openQArun` comment makes the openQA server unpack the pull request's repo artifact into its public assets, symlinks included. A top-level `repo` symlink makes it move every file of the linked server directory into the published build directory.

Security grounds: whoever opens a pull request on an allow-listed repository controls its `pr-*` mirror pipeline, which runs the branch's own `.gitlab-ci.yml`, and so the artifact; the routine `openQArun` comment of an allow-listed member is the only precondition. Shown with real openQA and Apache: the openqa-cli API key and secret were moved into the build directory and served over HTTP.

Both endpoints `unzip` the artifact into the published directory, then rename entries out of `repo/`, so a symlinked `repo` redirects the renames. The new `unpack_repo_artifact()` checks every entry with `zipfile`, extracts into a private staging directory and publishes with one `os.rename`. It allows only relative symlinks to regular files inside `repo/`, which Arch `repo-add` databases need.

Tested with real openQA, openqa-cli and Apache (openSUSE Leap 15.6 container, GitHub and GitLab served locally), through `run_test_pr`:

| Artifact | `main` | This commit |
|---|---|---|
| real core-admin and core-qrexec artifacts | 200, published | 200, published |
| `repo -> /var/lib/openqa/.config/openqa` | API key served, openqa-cli fails with 403 | 400, nothing moved |
| `repo/leak_db.txt -> /etc/openqa/database.ini` | file served by the openQA web UI | 400 |

`run_test` behaves the same; pyflakes reports nothing new. The production server wasn't tested; its permissions and proxy settings decide which directories are exposed there. [Proof and logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/proofs/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack/README.md).

<details><summary>Before: on main (75ca7bdb), symlinked artifacts are published and the linked server directories are emptied into the build directory</summary>

Cases: `real-core-admin` and `real-core-qrexec` are real `publish:repo` artifacts (GitLab jobs 18945262303 and 18935130851; the qrexec one has Arch `repo-add` symlinks). `file-symlink`: `repo/leak_db.txt -> /etc/openqa/database.ini`. `dir-symlink-db`, `-config`, `-api`: a top-level `repo` symlink to `/var/lib/openqa/db`, `/var/lib/openqa/.config/openqa` and `/var/lib/openqa/tests/qubesos/api`. `symlink-then-unzip-error`: a symlink followed by an entry that makes `unzip` exit 2. `*_dir_after` lists what is left in those three directories; `apache_*` and `webui_*` are HTTP fetches of the published files.

```
NAME="openSUSE Leap"
VERSION="15.6"
openQA-5.1770752472.11415649-lp156.8604.1.x86_64
openQA-client-5.1770752472.11415649-lp156.8604.1.x86_64
apache2-2.4.58-150600.5.41.1.x86_64
unzip-6.00-150000.4.14.1.x86_64
python312-3.12.13-150600.3.53.1.x86_64
Python 3.12.13
=== run 1: stock 75ca7bdb (run_test_pr) ===
{"count":1,"failed":[],"ids":[6],"scheduled_product_id":6}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[7],"scheduled_product_id":7}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[8],"scheduled_product_id":8}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[9],"scheduled_product_id":9}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[10],"scheduled_product_id":10}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[11],"scheduled_product_id":11}
cannot set deployments without github app
200 done
403 Forbidden
{"error":"no api key","error_status":403}
{"count":1,"failed":[],"ids":[12],"scheduled_product_id":12}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[13],"scheduled_product_id":13}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[14],"scheduled_product_id":14}
cannot set deployments without github app
200 done
checkdir error:  /var/lib/openqa/factory/repo/202612142000-devel/leak_db.txt exists but is not directory
                 unable to process leak_db.txt/trigger_rc2.
{"count":1,"failed":[],"ids":[15],"scheduled_product_id":15}
cannot set deployments without github app
200 done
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
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "symlink-then-unzip-error", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpkslk6s7x', '-d', '/var/lib/openqa/factory/repo/202612142000-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612142000-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612142100-devel"], "top_entries": ["escaped.txt", "key.pub", "repo"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "missing-repo-dir", "exception": "FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612142200-devel/repo'", "openqa_jobs_delta": 0, "repo_builds": ["202612142200-devel"], "top_entries": ["other"]}
```

</details>

<details><summary>After: with this commit (f6e79b1d), both real artifacts publish and every hostile artifact gets 400 with nothing moved</summary>

```
=== run 2: revised fix f6e79b1d (run_test_pr) ===
{"count":1,"failed":[],"ids":[18],"scheduled_product_id":18}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[19],"scheduled_product_id":19}
cannot set deployments without github app
200 done
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
400 invalid repo artifact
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
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "symlink-then-unzip-error", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "revised-f6e79b1d", "endpoint": "run_test_pr", "case": "missing-repo-dir", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
```

</details>

<details><summary>main again (3b2873d, same tree as 75ca7bdb): the same files are moved and served again</summary>

```
=== run 3: reverted 3b2873d == 75ca7bdb (run_test_pr) ===
{"count":1,"failed":[],"ids":[20],"scheduled_product_id":20}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[21],"scheduled_product_id":21}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[22],"scheduled_product_id":22}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[23],"scheduled_product_id":23}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[24],"scheduled_product_id":24}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[25],"scheduled_product_id":25}
cannot set deployments without github app
200 done
403 Forbidden
{"error":"no api key","error_status":403}
{"count":1,"failed":[],"ids":[26],"scheduled_product_id":26}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[27],"scheduled_product_id":27}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[28],"scheduled_product_id":28}
cannot set deployments without github app
200 done
checkdir error:  /var/lib/openqa/factory/repo/202612142000-devel/leak_db.txt exists but is not directory
                 unable to process leak_db.txt/trigger_rc2.
{"count":1,"failed":[],"ids":[29],"scheduled_product_id":29}
cannot set deployments without github app
200 done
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
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "symlink-then-unzip-error", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpsgt0fg2v', '-d', '/var/lib/openqa/factory/repo/202612142000-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612142000-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612142100-devel"], "top_entries": ["escaped.txt", "key.pub", "repo"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "missing-repo-dir", "exception": "FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612142200-devel/repo'", "openqa_jobs_delta": 0, "repo_builds": ["202612142200-devel"], "top_entries": ["other"]}
```

</details>

<details><summary>run_test (CI path) on main, with this commit, and on main again</summary>

```
=== SIBLING PATH: run_test (stock / revised / reverted) ===
{"count":1,"failed":[],"ids":[30],"scheduled_product_id":30}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[31],"scheduled_product_id":31}
cannot set deployments without github app
200 done
checkdir error:  /var/lib/openqa/factory/repo/202612141200-devel/leak_db.txt exists but is not directory
                 unable to process leak_db.txt/trigger_rc2.
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:47763/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "stock-75ca7bdb", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "repo", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:47763/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "stock-75ca7bdb", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["api-command-deadbeef", "repo -> /var/lib/openqa/db"], "db_dir_after": [], "apache_moved_db": [200, "{\"repo\": \"QubesOS/qubes-core-admin\", \"comment\": {\"body\": \"openQArun\"}}"]}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:47763/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "stock-75ca7bdb", "endpoint": "run_test", "case": "symlink-then-unzip-error", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpiedn0bu7', '-d', '/var/lib/openqa/factory/repo/202612141200-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612141200-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"count":1,"failed":[],"ids":[32],"scheduled_product_id":32}
cannot set deployments without github app
200 done
400 invalid repo artifact
400 invalid repo artifact
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51375/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "revised-f6e79b1d", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51375/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "revised-f6e79b1d", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51375/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "revised-f6e79b1d", "endpoint": "run_test", "case": "symlink-then-unzip-error", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"count":1,"failed":[],"ids":[33],"scheduled_product_id":33}
cannot set deployments without github app
200 done
{"count":1,"failed":[],"ids":[34],"scheduled_product_id":34}
cannot set deployments without github app
200 done
checkdir error:  /var/lib/openqa/factory/repo/202612141200-devel/leak_db.txt exists but is not directory
                 unable to process leak_db.txt/trigger_rc2.
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51097/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "repo", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51097/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["api-command-deadbeef", "repo -> /var/lib/openqa/db"], "db_dir_after": [], "apache_moved_db": [200, "{\"repo\": \"QubesOS/qubes-core-admin\", \"comment\": {\"body\": \"openQArun\"}}"]}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51097/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test", "case": "symlink-then-unzip-error", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpyvzzbwgt', '-d', '/var/lib/openqa/factory/repo/202612141200-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612141200-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
```

</details>

<details><summary>pyflakes before and after: the same single pre-existing warning</summary>

```
pyflakes version: 4.1.0 Python 3.12.13 on Linux
--- stock 75ca7bdb ---
/tmp/gitlab_api_stock.py:632:5: local variable 'job_details' is assigned to but never used
--- revised f6e79b1d ---
/tmp/gitlab_api_revised.py:703:5: local variable 'job_details' is assigned to but never used
py_compile: OK (Python 3.12.13)
```

</details>

Written with AI assistance.
