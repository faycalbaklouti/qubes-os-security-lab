# openqa-tests-qubesos: repo artifact symlinks in `gitlab_api.py`

The openQA trigger API downloads the `publish:repo` artifact of a GitLab job and unpacks it with `unzip` into `/var/lib/openqa/factory/repo/<buildid>/`, which openQA serves under `/assets/repo/`. For `run_test_pr` that job belongs to the pipeline of the pull request being tested. `unzip` restores symlinks, so the artifact can point published paths at server files. A top-level `repo` symlink also makes the rename loop move every file of the target directory into the published directory.

- Base `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`, fix `b7290b44996171db0e6a67548956d81bd2697a27` (`0001-api-refuse-symlinks-in-repo-artifact.patch`).
- Evidence tier: harness. The real `run_test_pr()` / `run_test()` from both versions run with real Info-ZIP `unzip` 6.00 in `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (Flask 3.1.3). GitHub, GitLab and `openqa-cli` are mocked (`run_test_pr_harness.py`, `run_test_harness.py`).
- Not tested: a real openQA web UI or the production host, including which directories `geekotest` can write, whether they share a filesystem with `factory/repo`, and whether symlinks are served.
- Host `qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`. No timing or memory claim, so KSM is irrelevant.

| Artifact | Stock | Fix | Fix reverted |
|---|---|---|---|
| benign | 200, published | 200, published | 200, published |
| `repo/leak.txt -> file` | 200, file readable via published path | 400, nothing published | 200, readable |
| top-level `repo -> dir` | 200, dir emptied into published dir | 400, dir intact | 200, emptied |

Must keep working (checked): benign artifacts publish with the same layout and post the openQA job through both `run_test_pr` and `run_test`. `pyflakes` shows no new warnings.

Reproduce: `podman run --rm -v $PWD:/exp qubesos-ci:latest bash -c 'python3 -m venv /tmp/v && /tmp/v/bin/pip -q install flask pyjwt python-dateutil requests && /tmp/v/bin/python /exp/run_test_pr_harness.py <gitlab_api.py> dir-symlink'` (cases: `benign`, `file-symlink`, `dir-symlink`).
