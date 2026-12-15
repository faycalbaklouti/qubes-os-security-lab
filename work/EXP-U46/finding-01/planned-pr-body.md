When an allow-listed member comments `openQArun` on a pull request, the trigger API downloads the `publish:repo` artifact of that pull request's GitLab pipeline. It unzips the artifact into `/var/lib/openqa/factory/repo/<buildid>/`, which openQA serves under `/assets/repo/`. `unzip` restores symlinks from the ZIP, so the pull request author decides what the published paths point at. This change refuses artifacts that contain any symlink.

Why this is a security issue: the attacker is the author of a pull request on a repository in `repo_allowlist`. They control that pull request's pipeline, so they control the artifact (assuming the `pr-*` pipeline uses the branch's own `.gitlab-ci.yml`, GitLab's default). The precondition is the routine `openQArun` comment by an allow-listed member. The boundary is the openQA server itself, not a test worker. In a harness running the real `run_test_pr()`:

- a `repo/leak.txt` symlink to a file made that file readable through the published directory
- a top-level `repo` symlink to a directory made the rename loop move every file of that directory into the published directory and leave it empty

Production layout was not checked (which directories `geekotest` can write, and whether they share a filesystem with `factory/repo`), so this is opened as a draft.

The fix moves the two identical download/unzip/rename blocks in `run_test` and `run_test_pr` into one helper. The helper removes the directory and returns HTTP 400 without posting an openQA job when `find -type l` finds a symlink.

| Artifact | Before | After |
|---|---|---|
| benign | published, job posted | published, job posted |
| `repo/leak.txt -> <file>` | file readable via `/assets/repo/...` | 400, nothing published |
| `repo -> <dir>` | dir emptied into published dir | 400, dir intact |

Tested with the real code of both versions and real `unzip` 6.00 in the `qubesos-ci` container; HTTP and `openqa-cli` were mocked. Not tested on a real openQA instance. Raw logs and harness: PROOF_URL

<details><summary>run_test_pr: stock, fix, fix reverted</summary>

```
host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; container qubesos-ci:latest
openqa-tests-qubesos base 75ca7bdbab520b1d09b50c30da3a412c19de3ac1, fix b7290b44996171db0e6a67548956d81bd2697a27
flask 3.1.3
{"module": "gitlab_api_stock.py", "case": "benign", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["host", "key.pub", "repo"], "secret_readable_via_published": false, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_stock.py", "case": "file-symlink", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["key.pub", "leak.txt -> /tmp/tmp9hw1b0cy/etc_default_gitlab-api", "repo"], "secret_readable_via_published": true, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_stock.py", "case": "dir-symlink", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["api-command-x", "repo -> /tmp/tmpjprxvtsh/db"], "secret_readable_via_published": false, "internal_db_after": []}
{"module": "gitlab_api_patched.py", "case": "benign", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["host", "key.pub", "repo"], "secret_readable_via_published": false, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_patched.py", "case": "file-symlink", "http_status": 400, "body": "symlinks are not allowed in the repo artifact", "openqa_jobs_posted": 0, "published": [], "secret_readable_via_published": false, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_patched.py", "case": "dir-symlink", "http_status": 400, "body": "symlinks are not allowed in the repo artifact", "openqa_jobs_posted": 0, "published": [], "secret_readable_via_published": false, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_reverted.py", "case": "benign", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["host", "key.pub", "repo"], "secret_readable_via_published": false, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_reverted.py", "case": "file-symlink", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["key.pub", "leak.txt -> /tmp/tmpih126rce/etc_default_gitlab-api", "repo"], "secret_readable_via_published": true, "internal_db_after": ["api-command-x"]}
{"module": "gitlab_api_reverted.py", "case": "dir-symlink", "http_status": 200, "body": "done", "openqa_jobs_posted": 1, "published": ["api-command-x", "repo -> /tmp/tmph9cfe3fi/db"], "secret_readable_via_published": false, "internal_db_after": []}
```
</details>

<details><summary>run_test (CI publish path) and pyflakes</summary>

```
{"module": "gitlab_api_stock.py", "path": "run_test", "case": "benign", "status": 200, "jobs_posted": 1, "published": ["key.pub", "repo", "vm"], "internal_after": ["state"]}
{"module": "gitlab_api_stock.py", "path": "run_test", "case": "dir-symlink", "status": 200, "jobs_posted": 1, "published": ["repo", "state"], "internal_after": []}
{"module": "gitlab_api_patched.py", "path": "run_test", "case": "benign", "status": 200, "jobs_posted": 1, "published": ["key.pub", "repo", "vm"], "internal_after": ["state"]}
{"module": "gitlab_api_patched.py", "path": "run_test", "case": "dir-symlink", "status": 400, "jobs_posted": 0, "published": [], "internal_after": ["state"]}
--- pyflakes stock vs patched (new warnings only matter)
stock: 1 warnings, patched: 1 warnings
no new pyflakes warnings
```
</details>

Written with AI assistance.
