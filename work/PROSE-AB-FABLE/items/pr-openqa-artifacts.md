TITLE: api: symlinks in a PR's repo artifact expose openQA server files [sec:low]

A pull request's CI artifact can make the openQA server publish its own files, or move them out of place, when a maintainer starts tests for that PR with `openQArun`.

Security grounds: whoever opens a PR on an allow-listed repository controls its GitLab pipeline, hence the `publish:repo` artifact. With it they reach openQA server files outside the published directory once an allow-listed member comments `openQArun`. Shown with real openQA and Apache in a container: a top-level `repo` symlink moved `client.conf`, with its API key, into the published directory.

The trigger unpacks the artifact with `unzip`, which restores symlinks, into the published directory, then moves `repo/`'s content up one level. Both endpoints (`run_test`, `run_test_pr`) now check the archive with `zipfile`, extract into a private staging directory and publish with one rename. Relative symlinks to regular files inside `repo/` stay allowed, because Arch's `repo-add` puts them in real artifacts.

Tested through `run_test_pr` with real openQA, `openqa-cli` and Apache in an openSUSE Leap 15.6 container, with GitHub and GitLab served locally:

| Artifact | Stock | With this PR |
|---|---|---|
| real qubes-core-qrexec artifact (has Arch `repo-add` symlinks) | 200, published | 200, published |
| `leak_db.txt -> /etc/openqa/database.ini` | 200, the web UI serves the file | 400, nothing published |
| `repo -> /var/lib/openqa/.config/openqa` | `client.conf` moved out, Apache serves it | 400, directory untouched |

Reverting the change brings the stock results back, and `run_test` gives the same results. openqa.qubes-os.org itself was not checked. Record: <PROOF_URL>

<details><summary>Before (stock 75ca7bdb, run_test_pr): symlinked files are published, and a top-level repo symlink empties server directories into the published one</summary>

One JSON line per test artifact, after the output of the calls themselves. It gives the endpoint's answer, the number of openQA jobs created, the entries of the published directory (`top_entries`), the content left in the three server directories used as targets (`*_dir_after`), and what Apache (`apache_*`) and the openQA web UI (`webui_*`) returned for the published path. The two `real-*` artifacts were downloaded from GitLab jobs of qubes-core-admin and qubes-core-qrexec. `unzip-fails-midway` holds `leak_db.txt -> /etc/openqa/database.ini` followed by `leak_db.txt/trigger_rc2`, which makes `unzip` exit 2 after it restored the link.

```text
host=9734694b1035 boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636
NAME="openSUSE Leap"
VERSION="15.6"
openQA-5.1770752472.11415649-lp156.8604.1.x86_64
openQA-client-5.1770752472.11415649-lp156.8604.1.x86_64
apache2-2.4.58-150600.5.41.1.x86_64
unzip-6.00-150000.4.14.1.x86_64
python312-3.12.13-150600.3.53.1.x86_64
Python 3.12.13
=== stock 75ca7bdb (run_test_pr) ===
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
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "unzip-fails-midway", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpkslk6s7x', '-d', '/var/lib/openqa/factory/repo/202612142000-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612142000-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612142100-devel"], "top_entries": ["escaped.txt", "key.pub", "repo"]}
{"mode": "stock-75ca7bdb", "endpoint": "run_test_pr", "case": "missing-repo-dir", "exception": "FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612142200-devel/repo'", "openqa_jobs_delta": 0, "repo_builds": ["202612142200-devel"], "top_entries": ["other"]}
```

</details>

<details><summary>After (f6e79b1d, run_test_pr): both real artifacts are published, every other test artifact gets 400 and leaves nothing behind</summary>

```text
=== fix f6e79b1d (run_test_pr) ===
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
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "real-core-admin", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141100-devel"], "top_entries": ["host", "key.pub", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "file-symlink", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "rel-escape-via-repo", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "rel-escape-parent", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "dir-symlink-db", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "dir-symlink-config", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "dir-symlink-api", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "in-tree-dir-symlink", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "chained-symlink", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "unzip-fails-midway", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{"mode": "fix-f6e79b1d", "endpoint": "run_test_pr", "case": "missing-repo-dir", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
```

</details>

<details><summary>Reverted (same tree as 75ca7bdb, run_test_pr): the stock results are back</summary>

```text
=== reverted 3b2873d == 75ca7bdb (run_test_pr) ===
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
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "unzip-fails-midway", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpsgt0fg2v', '-d', '/var/lib/openqa/factory/repo/202612142000-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612142000-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "zipslip", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612142100-devel"], "top_entries": ["escaped.txt", "key.pub", "repo"]}
{"mode": "reverted-75ca7bdb", "endpoint": "run_test_pr", "case": "missing-repo-dir", "exception": "FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/openqa/factory/repo/202612142200-devel/repo'", "openqa_jobs_delta": 0, "repo_builds": ["202612142200-devel"], "top_entries": ["other"]}
```

</details>

<details><summary>The same check through run_test (stock, fix, reverted): the real artifact is published each time, the symlink artifacts only without the fix</summary>

```text
=== run_test (stock / fix / reverted) ===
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
{"mode": "stock-75ca7bdb", "endpoint": "run_test", "case": "unzip-fails-midway", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpiedn0bu7', '-d', '/var/lib/openqa/factory/repo/202612141200-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612141200-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
{"count":1,"failed":[],"ids":[32],"scheduled_product_id":32}
cannot set deployments without github app
200 done
400 invalid repo artifact
400 invalid repo artifact
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51375/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "fix-f6e79b1d", "endpoint": "run_test", "case": "real-core-qrexec", "http_status": 200, "http_body": "done", "openqa_jobs_delta": 1, "repo_builds": ["202612141000-devel"], "top_entries": ["host", "key.pub", "vm"], "apache_key_pub": [200, "-----BEGIN PGP PUBLIC KEY BLOCK-----\n\nmQ"], "apache_fc44_repomd": [200, "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<"], "apache_trixie_release": [200, "Label: Test repo\nSuite: trixie\nCodename:"], "apache_arch_db_targz": 200, "arch_db_symlink": "qubes-test.db.tar.gz", "webui_arch_db_link": 200}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51375/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "fix-f6e79b1d", "endpoint": "run_test", "case": "dir-symlink-db", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
{'web_url': 'https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/1', 'ref': 'main', 'name': 'publish:openqa', 'pipeline': {'project_id': 22463399, 'id': 55}}
{'PULL_REQUESTS': 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'REPO_JOB': 'http://127.0.0.1:51375/QubesOS/qubes-continuous-integration/-/jobs/3'}
{"mode": "fix-f6e79b1d", "endpoint": "run_test", "case": "unzip-fails-midway", "http_status": 400, "http_body": "invalid repo artifact", "openqa_jobs_delta": 0, "repo_builds": [], "db_dir_after": ["api-command-deadbeef"], "config_dir_after": ["client.conf"], "api_dir_after": ["sentinel_api.py"]}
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
{"mode": "reverted-75ca7bdb", "endpoint": "run_test", "case": "unzip-fails-midway", "exception": "CalledProcessError: Command '['unzip', '-q', '/tmp/tmpyvzzbwgt', '-d', '/var/lib/openqa/factory/repo/202612141200-devel']' returned non-zero exit status 2.", "openqa_jobs_delta": 0, "repo_builds": ["202612141200-devel"], "top_entries": ["leak_db.txt -> /etc/openqa/database.ini"], "apache_bypass_leak_db": 403, "webui_bypass_leak_db": [200, "[production]\ndsn = DBI:Pg:dbname=openqa\n"]}
```

</details>

<details><summary>pyflakes: the same single warning before and after</summary>

```text
pyflakes version: 4.1.0 Python 3.12.13 on Linux
--- stock 75ca7bdb ---
/tmp/gitlab_api_stock.py:632:5: local variable 'job_details' is assigned to but never used
--- fix f6e79b1d ---
/tmp/gitlab_api_fix.py:703:5: local variable 'job_details' is assigned to but never used
py_compile: OK (Python 3.12.13)
```

</details>

Written with AI assistance.
