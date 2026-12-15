# finding-01: openQA test trigger publishes and moves files through symlinks in a pull request's repo artifact

**Kind / priority (proposed, the priority judge decides):** `sec:low`
**Component:** `QubesOS/openqa-tests-qubesos` `api/gitlab_api.py` at `75ca7bdbab52` (2026-12-11)
**Evidence tier:** harness. The real `run_test_pr()` and `run_test()` code of `gitlab_api.py` run with real Info-ZIP `unzip` 6.00 in the `qubesos-ci:latest` container. GitHub, GitLab and `openqa-cli` are mocked. **Not** tested against a real openQA web UI or the production host.

## Why it is a security issue

- **Attacker:** anyone who opens a pull request on a QubesOS repository in the openQA `repo_allowlist` (for example `qubes-core-admin`, `qubes-linux-kernel`, `qubes-vmm-xen`).
- **What they control:** the GitLab pipeline of the PR's `pr-*` mirror branch, including the job whose name contains `publish:repo` and therefore the ZIP artifact of that job. This assumes the pr-* pipeline uses the branch's own `.gitlab-ci.yml`, which is GitLab's default; the QubesOS project settings were not checked.
- **Precondition:** an allow-listed member comments `openQArun` on the PR. That is the routine way to get a PR tested; `USER_ALLOWLIST` gates who comments, not who wrote the PR.
- **Boundary crossed:** a pull request's CI artifact reaches files on the openQA server (user `geekotest`) outside `/var/lib/openqa/factory/repo/<buildid>/`, which is served at `https://openqa.qubes-os.org/assets/repo/<buildid>/`.
- **What was shown (harness):**
  - A symlink entry `repo/leak.txt -> <file>` is restored by `unzip` and lands in the published directory. Reading it through the published path returned the file's content (a stand-in secrets file).
  - A ZIP whose top-level `repo` entry is a symlink to a directory makes the `os.rename` loop move **every file of that directory** into the published directory. The source directory is left empty.
- **Not shown:** which directories `geekotest` can write on the production host, whether they share a filesystem with `factory/repo` (`os.rename` needs that), and whether the asset server follows symlinks. The likeliest target is `/var/lib/openqa/db` (`STATE_DIR`), which this same service writes under the same `/var/lib/openqa` tree.

Workers already run PR packages as dom0 on test machines (sub-f1 hardening note). This finding is different: it reaches the openQA **server**, not a test worker.

## Fix

`patch/0001-api-refuse-symlinks-in-repo-artifact.patch`: moves the two identical download/unzip/rename blocks (`run_test`, `run_test_pr`) into one helper `unpack_repo_artifact()`, which refuses the artifact (HTTP 400, directory removed, no openQA job posted) when `find <dir> -type l` finds any symlink. Net +31/-26 lines.

## Three-arm result (`poc/three-arm-run.log`, `poc/run_test-regression.log`)

| Artifact | Stock `75ca7bdb` | Patched `b7290b44` | Patch reverted |
|---|---|---|---|
| benign (`repo/key.pub`, `repo/host/...`) via `run_test_pr` | 200, published | 200, published | 200, published |
| `repo/leak.txt -> secret` via `run_test_pr` | 200, secret readable via published path | **400**, nothing published, no job | 200, secret readable |
| top-level `repo -> internal dir` via `run_test_pr` | 200, internal dir emptied into published dir | **400**, internal dir intact | 200, emptied |
| benign via `run_test` (CI publish job path) | 200 | 200 | n/a |
| top-level `repo` symlink via `run_test` | 200, emptied | **400** | n/a |

Must keep working: benign artifacts published with the same layout (`key.pub`, `host/`, `vm/`), openQA job posted, PR deployment status path unchanged. All checked above. `pyflakes`: same single pre-existing warning before and after.

host `qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`; KSM not relevant (no timing or memory claim).
