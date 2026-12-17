# Lead: `openqa-tests-qubesos` `api/gitlab_api.py` unanchored regex validation bypass, JSON/SSRF injection, and openQA shell-variable injection

- **Plausible severity:** Medium (Qubes OS CI / openQA infrastructure; outside the end-user Qubes OS 4.3.2 dom0/guest threat model, folder `02`).
- **Status:** Unverified static-analysis lead for follow-up verifier lane (not reported in Advisory 75 / `EXP-U46` / `QubesOS/openqa-tests-qubesos#70`).
- **Triggering static hits:** `semgrep` (`subprocess-injection`, `dangerous-subprocess-use`) at `api/gitlab_api.py:394`; `bandit` (`B113:request_without_timeout`) at `api/gitlab_api.py:337`.

## Code references

- `QubesOS/openqa-tests-qubesos` at `644af7f15db194434ab935113eb4a59bcd43be29`:
  - `api/gitlab_api.py:489-515` (`run_test_pr`): comment validation uses `re.match(r"[a-zA-Z0-9_,= -]*", comment_body)` with no end anchor (`$` / `\Z`) and a `*` quantifier, so it matches every string unconditionally.
  - `api/gitlab_api.py:440-469` (`schedule_pr_build`): assumes `# basic value validation done by the caller already` (line 460) and forwards 13 parameters (`SELINUX_TEMPLATES`, `UPDATE_TEMPLATES`, `TEST_TEMPLATES`, `DEFAULT_TEMPLATE`, `TEST`, `MACHINE`, `FLAVOR`, `KERNEL_VERSION`, `DISTUPGRADE_TEMPLATES`, `QUBES_TEST_MGMT_TPL`, `WHONIX_REPO`, `MAJOR_XEN_UPDATE`, `GUIVM_ANSIBLE`) verbatim to the GitLab pipeline trigger (`ref="main"`).
  - `api/gitlab_api.py:299-399` (`run_test`): reads `req_values = request.get_json()` (line 307), merges GitLab pipeline env vars (line 321), constructs `buildid` and `repo_dir = TARGET_REPO_DIR + '/' + buildid` from unvalidated `VERSION` and `TEST_TEMPLATES` (lines 325-349), fetches `requests.get(req_values['REPO_JOB'] + '/artifacts/download')` with no host/scheme validation or timeout (line 337), and forwards the unvalidated settings to `openqa-cli api -X POST isos ...` (lines 393-398).
  - `api/gitlab_api.py:228`: non-constant-time `!=` comparison on `X-Hub-Signature-256` HMAC (should use `hmac.compare_digest`).
  - `api/gitlab_api.py:666`: `/api/run_test_iso` forwards unvalidated query param `request.args.get('KERNEL_VERSION', 'stable')` to `openqa-cli`.
  - Downstream shell-command interpolation in openQA test modules: `tests/update.pm:70` (`WHONIX_REPO` in single-quoted `printf`), `tests/update2.pm:155` (`WHONIX_REPO` in `sed`), `tests/system_tests.pm:52,57` (`TEST_TEMPLATES`, `QUBES_TEST_MGMT_TPL`), `tests/distupgrade_template.pm:38` (`DISTUPGRADE_TEMPLATES`), `tests/selinux_install.pm:37` (`SELINUX_TEMPLATES`), and `tests/switch_template.pm:32` (`DEFAULT_TEMPLATE`).
- `QubesOS/qubes-continuous-integration` at `47b178b862fb52a1a0890ede14534676cf133589`:
  - `scripts/start-openqa-repo:9-46`: builds `params.txt` JSON via shell `echo` string interpolation without JSON escaping (for example `, "WHONIX_REPO": "$WHONIX_REPO"`), then posts it with the trusted `CI_JOB_TOKEN` to `https://openqa.qubes-os.org/api/run_test`.

## Data path

1. A GitHub PR comment starting with `openQArun` (with a valid `PR_LABEL=<label>` plus one or more additional `KEY=VALUE` tokens containing non-space characters such as quotes, slashes, or shell metacharacters) arrives at `/api/github-event` -> `run_test_pr()`.
2. Line 492's `re.match(r"[a-zA-Z0-9_,= -]*", comment_body)` succeeds on the empty or alphanumeric prefix before any disallowed characters, bypassing the intended character allowlist.
3. Because `PR_LABEL` is present and valid (`\A[a-z0-9-]+\Z`), `run_test_pr()` skips the per-field checks on lines 516-527 and calls `schedule_pr_build(comment_params, pr_details)`.
4. `schedule_pr_build()` triggers a GitLab CI pipeline on `ref="main"` (which passes `verify_if_job_allowed()`'s `branch_allowlist`), passing the unvalidated values as GitLab CI variables.
5. In the triggered pipeline, `scripts/start-openqa-repo` writes those variables unescaped into JSON (`params.txt`) and sends them to `POST /api/run_test` authenticated by `CI_JOB_TOKEN`.
   - Values containing `"` and `,` can inject additional JSON properties into `params.txt`, including overriding `"REPO_JOB"` or `"VERSION"`. Because `REPO_JOB` is not a pipeline variable returned by the GitLab variables API (line 321), the injected `"REPO_JOB"` value survives in `req_values` and reaches `requests.get(req_values['REPO_JOB'] + '/artifacts/download')` (line 337, SSRF + arbitrary archive fetch).
   - Unvalidated `VERSION` and `TEST_TEMPLATES` reach `buildid` and `repo_dir = TARGET_REPO_DIR + '/' + buildid` (lines 325-349).
   - Unvalidated values for `WHONIX_REPO`, `TEST_TEMPLATES`, `DEFAULT_TEMPLATE`, `QUBES_TEST_MGMT_TPL`, `DISTUPGRADE_TEMPLATES`, and `SELINUX_TEMPLATES` are passed to `openqa-cli api -X POST isos ...` and interpolated unquoted into shell commands executed inside openQA test jobs (`tests/update.pm:70`, `tests/update2.pm:155`, `tests/system_tests.pm:52,57`, etc.).

## Threat-model placement

- **Who controls the input:** In the default configuration (`config_defaults['user_allowlist'] = None`, line 40), any GitHub user who can comment on a PR in an allowlisted `QubesOS/*` repository; when `USER_ALLOWLIST` is configured in production, an allowlisted commenter (or any compromise of an allowlisted GitLab job calling `/api/run_test`).
- **Boundary crossed:** Untrusted GitHub PR comment (or GitLab CI build job) -> Qubes openQA trigger API server (SSRF via `REPO_JOB`, unvalidated `buildid` directory path) and openQA worker test environment (shell-command injection through openQA job settings).
- **Relation to prior work:** Distinct from Advisory 75 (`QubesOS/openqa-tests-qubesos#70` / `EXP-U46-01`), which addressed only symlink extraction inside `unzip` of the repo artifact. Even with `#70` applied, line 492's broken regex, `start-openqa-repo`'s unescaped JSON construction, `REPO_JOB` SSRF, and unvalidated openQA variables remain present.

## Minimal verification idea (defensive)

1. Unit check on `run_test_pr()` using Flask's `test_client()` with a mocked GitHub webhook/API and mocked `requests.post` for `gitlab_trigger_url`: send a comment containing `openQArun PR_LABEL=test` alongside a benign non-alphanumeric marker in `WHONIX_REPO` (for example containing quotes or semicolons) and observe that `run_test_pr()` returns HTTP 200 instead of 400 and forwards the unvalidated string in `variables[WHONIX_REPO]`.
2. Unit check on `scripts/start-openqa-repo` with a stub `curl`: confirm that a quote-containing `WHONIX_REPO` value breaks out of the JSON string in `params.txt` and alters the parsed `REPO_JOB` key when loaded with `json.loads()`.
3. Unit check on `POST /api/run_test` with mocked `verify_if_job_allowed()` and a local loopback HTTP listener: verify that an arbitrary `REPO_JOB` URL in the JSON body triggers an outbound `requests.get()` request to the supplied host rather than being restricted to `https://gitlab.com/...`.
4. **Defensive remediation direction (for a Claude writer lane if confirmed):** Replace `re.match(r"[a-zA-Z0-9_,= -]*", ...)` with `re.fullmatch(...)`, enforce strict per-parameter allowlist regexes in both `schedule_pr_build()` and `run_test()` (including `VERSION`, `TEST_TEMPLATES`, `KERNEL_VERSION`, and all forwarded variables), validate `REPO_JOB` against `https://gitlab.com/` with `timeout=`, construct `params.txt` with `jq -n --arg` in `start-openqa-repo`, and switch `verify_webhook_obj()` to `hmac.compare_digest()`.
