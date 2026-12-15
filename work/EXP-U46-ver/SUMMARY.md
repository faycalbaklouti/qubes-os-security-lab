# EXP-U46-ver: adversarial verification of EXP-U46

**Model attribution (mandatory disclosure):** Audit lane `EXP-U46` ran on `ai-gateway/gemini/gemini-4-neon` (xhigh). Verification lane `EXP-U46-ver` was assigned `anthropic/claude-fable-5-2` (max), which ran initial file reads and then declined the turn under a usage-policy / safety stop. All analysis, upstream code and GitLab CI checks, live openSUSE Leap 15.6 `openQA` + `apache2` reproduction, patch revision, three-arm testing, and verdicts below were performed by `ai-gateway/gemini/gemini-4-neon` (thinking xhigh). Because that is the same model family as `EXP-U46`, an independent second-family review has **not** yet completed; the standing judge worker must run an independent cross-family code review and Opus 5.5 prose pass before posting.

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| EXP-U46-01: `openqa-tests-qubesos` `api/gitlab_api.py` repo-artifact symlinks | **confirmed** (EXP-U46 patch `b7290b44` **rejected** and replaced by `f6e79b1d`) | real `openQA` + `apache2` + `openqa-cli` in openSUSE Leap 15.6 container (three arms + real `qubes-core-admin` / `qubes-core-qrexec` artifacts; local HTTP for GitHub/GitLab) | `sec:low` | PR against `QubesOS/openqa-tests-qubesos` `main` (replaces withdrawn `EXP-U46-openqa-repo-artifact-symlinks-pr`; manifest `EXP-U46-ver-openqa-repo-artifact-unpack-pr.json`) | `proof-for-publish/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack/` |
| EXP-U46-02: `qubes-builderv2` `is_safe_dep()` accepts flags/URLs | **confirmed** (non-security; EXP-U46 patch also drops `:` used by Debian `python3:any`) | unit check on unmodified `12fc331b832e` (`raw-logs/builderv2-02-03-check.log`) | `bug:low` | tracker only (non-security submissions stopped) | n/a (`raw-logs/builderv2-02-03-check.log`) |
| EXP-U46-03: `qubes-builderv2` `deep_check()` allows absolute paths | **confirmed** (non-security) | source + unit check on unmodified `12fc331b832e` (`raw-logs/builderv2-02-03-check.log`) | `bug:low` | tracker only (non-security submissions stopped) | n/a (`raw-logs/builderv2-02-03-check.log`) |

## EXP-U46-01 details

- **Attack chain verified against upstream and live GitLab metadata:** `ci_config_path` is `None` (default `.gitlab-ci.yml`) on checked `QubesOS/*` GitLab repos (`qubes-core-admin`, `qubes-linux-kernel`, `qubes-vmm-xen`, `qubes-core-agent-linux`, `qubes-gui-daemon`, `qubes-continuous-integration`). External PRs are automatically mirrored by `fepitre-bot` to unprotected `pr-*` branches (verified on `qubes-core-qrexec` `pr-258` and `qubes-ansible` `pr-7` commit `a1a1bc57`, which includes `.gitlab-ci.yml` changes verbatim). `gitlab-runner` preserves symlinks in `artifacts.zip` via `os.Lstat` + `createZipSymlinkEntry` (`helpers/archives/zip_create.go`, `commands/helpers/file_archiver.go`).
- **Real openSUSE Leap 15.6 `openQA` + `apache2` observations (`raw-logs/openqa-three-arm-e2e.log`):**
  - Stock Apache (`configure-web-proxy -p apache`, `Options None` in `/etc/apache2/httpd.conf`) **blocks** file symlinks (`HTTP 403 AH00037: Symbolic link not allowed`), whereas `openqa-webui-daemon` (running as `geekotest`, port 9526) serves `repo/leak_db.txt -> /etc/openqa/database.ini` (mode `0640 geekotest:root`) with **HTTP 200** (and nginx defaults to following symlinks).
  - Top-level `repo` directory symlinks **defeat stock Apache `Options None`**: `os.rename` moves regular files out of `/var/lib/openqa/db`, `/var/lib/openqa/.config/openqa`, and `/var/lib/openqa/tests/qubesos/api` into `/var/lib/openqa/factory/repo/<buildid>/`, emptying those directories, breaking `openqa-cli` (`403 no api key` once `client.conf` is moved), and serving the moved regular files over **stock Apache HTTP 200**.
  - Info-ZIP `unzip 6.00` (tested on Debian, Fedora `qubesos-ci`, and openSUSE Leap 15.6 `unzip-6.00-150000.4.14.1`) refuses symlink write-through (`checkdir error`, rc=2) and strips `../`, so there is no arbitrary file write during `unzip`.
- **Two defects proven in EXP-U46's patch `b7290b44` (`raw-logs/u46-patch-defects.md`):**
  1. **Production regression:** real `QubesOS/qubes-core-qrexec` `devel:publish:repo` artifact (job `18935130851`, 9.5 MB) contains legitimate Arch Linux `repo-add` symlinks `repo/vm/archlinux/pkgs/qubes-test.db -> qubes-test.db.tar.gz` and `qubes-test.files -> qubes-test.files.tar.gz`. EXP-U46's patch rejected it with HTTP 400.
  2. **Security bypass:** a ZIP with `leak_db.txt -> /etc/openqa/database.ini` followed by `leak_db.txt/trigger_rc2` extracts the symlink then makes `unzip` exit 2, raising `CalledProcessError` before `find`/`rmtree` run and leaving the symlink published in `TARGET_REPO_DIR`.
- **Revised fix `f6e79b1dc0cc948ab9257554a24c72f44915bf1c`:** replaces external `unzip`/`find` with stdlib `zipfile` validation + extraction into a mode-`0700` staging dir under `TARGET_REPO_DIR` with `finally` cleanup, allowing only relative regular-file symlinks whose lexical walk never leaves `repo/`, and publishing atomically via `os.rename`. Passed all three arms (stock -> fix -> revert) on `run_test_pr` and `run_test`, including both real `qubes-core-admin` (`18945262303`) and `qubes-core-qrexec` (`18935130851`) artifacts, with zero new `pyflakes` warnings (`raw-logs/pyflakes-check.log`).
- **Duplicate check:** 0 hits on `QubesOS/openqa-tests-qubesos`, `submissions.md`, `tracker/`, and `JUDGE-QUEUE/`. EXP-U46's unclaimed `EXP-U46-openqa-repo-artifact-symlinks-pr.json` moved to `JUDGE-QUEUE/held/` and replaced by `JUDGE-QUEUE/items/EXP-U46-ver-openqa-repo-artifact-unpack-pr.json`.
- **Not verified:** live `openqa.qubes-os.org` host permissions/proxy options and real GitHub/GitLab webhook delivery.

## EXP-U46-02 and EXP-U46-03 details

- Both reproduced cleanly on current `qubes-builderv2` `main` (`12fc331b832e7384ceeba902a2af6978464857cc`, `raw-logs/builderv2-02-03-check.log`).
- Both are non-security hardening bugs (`EXP-U46-02` requires a maintainer to manually run `qb list-deps update` and commit the YAML diff; `EXP-U46-03` requires a signed commit from a trusted maintainer under default `VerificationMode.SignedCommit`). Under the 14 Dec stop on non-security submissions, neither gets a queue item.
- Caveat on EXP-U46-02's patch: removing `:` from `_NAME_RE` also rejects Debian multiarch build-depends like `python3:any` (confirmed accepted on stock in `raw-logs/builderv2-02-03-check.log`).

## Spot-check of `covered-clean.md`

Spot-checked on upstream `main` and confirmed accurate:
- `QubesExecutor.copy_out` symlink escape across PR #274: refuted by `qubes-linux-utils/qrexec-lib/validator-test.c` lines 279-295 (top-level symlinks and parent escapes rejected).
- `qubes-builderv2/qubesbuilder/executors/*.py`: zero bind mounts of `artifacts/`.
- `qubes-builderv2/qubesbuilder/config.py` `get_needs()`: reads only `component.kwargs` from `builder.yml`, not `.qubesbuilder`.
- `qubes-builderv2/qubesbuilder/cli/cli_cleanup.py`: `distfiles` only unlinks existing children inside `distfiles_dir / component.name`.

## Lab cleanup

Throwaway openSUSE container `exp-u46-ver-openqa` and pulled image `registry.opensuse.org/devel/openqa/containers15.6/openqa_webui:latest` removed; `podman ps -a --filter name=exp-u46-ver` empty. No shared Qubes hosts or nested labs were touched.
