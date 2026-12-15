# Management Repositories Family Guide (Salt and Ansible)

Covers all nine Qubes OS management repositories: `qubes-ansible`, `qubes-ansible-collections`, `qubes-mgmt-salt`, `qubes-mgmt-salt-base`, `qubes-mgmt-salt-base-config`, `qubes-mgmt-salt-base-topd`, `qubes-mgmt-salt-dom0-qvm`, `qubes-mgmt-salt-dom0-update`, and `qubes-mgmt-salt-dom0-virtual-machines`.

## 1. What holds across this family

- **Trust boundary and disposable isolation:** both Salt (`qubesctl` / `qubessalt`) and Ansible (`qubes_proxy`) execute remote qube configuration inside an isolated, networkless `disp-mgmt-<vm>` disposable (name capped at 31 chars), granting temporary qrexec rules under `fcntl.lockf(LOCK_EX)` and tearing down policies and the disposable in `finally:`. Any stdout/stderr coming back from a managed qube or UpdateVM is untrusted and must be stripped of control characters before logging or printing (`filter_control_chars` in `qubes_proxy.py:94`, printable-ASCII strip in `qubessalt/__init__.py:180`, `_sanitize_output` + regex allowlists in `qubes_dom0_update.py:62-66, 186-201`).
- **Release ownership:** in all nine repos, only `marmarek` bumps `version`, `rel`, `FORMULA` (`version:`), and `debian/changelog` in dedicated release commits (`version X.Y.Z` for Salt, `version X.Y.Z-R` for Ansible). PRs must never bump version files, `FORMULA` versions, `galaxy.yml` versions, or changelogs.
- **Signing and commit hygiene:** commits are GPG-signed (`338/339` non-merge commits since 2024-12-14 carry a signature), almost never end subjects with a period (`1/336` human commits; 3 AI-assisted commits excluded), carry zero fixup commits, and do not add `Signed-off-by:` or `Co-authored-by:` tool trailers.
- **Terse, plain-prose PR descriptions:** across all 298 human-merged PRs in the nine repositories, median visible length is **8.0 words** (p75 **30.0**, non-empty median **17**; Salt `n=244`: median **6.0**, p75 **26.0**; Ansible `n=54`: median **26.5**, p75 **55.0**). Zero of 298 use `<details>` folds, and only 5/298 (1.7%) use Markdown headings.
- **Owning-layer discipline in reviews:** across 376 substantive human review items (`marmarek` accounts for 510 reviews/comments across the 9 repos, followed by `ben-grande` with 46), reviewers consistently send work to its owning package or layer — `qubes-mgmt-salt-base` instead of `dom0-qvm` (`dom0-qvm#39`), `qubes-mgmt-salt` instead of `base-config` (`base-config#11`, `#13`), `qubesd`/`qvm-template` instead of `qubes-ansible` workarounds (`qubes-ansible#35`, `#57`), and RPM packages/Ansible modules instead of ad-hoc playbook shell commands (`qubes-ansible-collections#1`, `#4`).
- **Qrexec policy conventions:** generated policy files under `/etc/qubes/policy.d/` and `/run/qubes/policy.d/` use lowercase filenames with numeric priority prefixes (`30-*`, `45-*`, `50-*`) and `0660`/`0664` `root:qubes` permissions.
- **No silent overwrites of user state:** Salt VM states skip existing VMs via `qvm/template.jinja` `load()` unless `force: true`; config edits use `file.replace` (`dom0-update`) or `replace: False` (`base-config`); Ansible deploy tests clone templates rather than mutating the base template (`tests/setup.yml`).

## 2. Where the repositories differ

| Dimension | `qubes-ansible` | `qubes-ansible-collections` | Core/base Salt (`salt`, `base`, `base-topd`, `dom0-qvm`) | `qubes-mgmt-salt-dom0-update` | Pure-SLS Salt (`base-config`, `dom0-virtual-machines`) |
|---|---|---|---|---|---|
| Languages | Python 3 + Bash | YAML/Ansible + Jinja2 | Python 3 + SLS/YAML + Bash | Forked Salt Python (`yumpkg.py`) + SLS + `sh`/`bash` | SLS/top YAML + Jinja2 only |
| CI linters | `black -l80` (`.lint`, no pylint) | `yamllint` (120 cols), `ansible-lint`, `shellcheck` | **None** (builds only) | **None** (builds only) | **None** (builds only) |
| CI tests | `pytest` + `coverage` in dom0 & `mgmtvm`, `antsibull-docs` `pages` | `ansible-playbook tests/test.yml` in Qubes 4.3 KVM | **None** (manual `qubesctl` / `tests/tests-salt-call`) | **None** (manual `qubesctl`) | **None** (manual `qubesctl` / openQA) |
| Python quotes & cols | Double quotes (`black -l80`) | N/A (YAML <= 120, leading `---`) | Single quotes, <= 80 cols (except `dom0-qvm` legacy lines) | Double quotes (upstream Salt style, `# QUBES-DOM0` markers) | N/A (2-space YAML, vim modeline, no `---`) |
| Error idiom | `module.fail_json()`, `QubesProxyError`, `qubesadmin.exc` | `ansible.builtin.assert` with `fail_msg` | `SaltInvocationError`, `CommandExecutionError`, `SaltRenderError`, `Status` | `CommandExecutionError`, `SaltInvocationError` | Salt state `require:` / `qvm.check` |
| Packaging | 2 RPM specs, `debian/`, `archlinux/` | 1 RPM spec (host+vm) | `FORMULA` + `Makefile.install`; explicit `%files`; `debian/` on VM-capable repos, unused `debian.dom0/` on `dom0-*` | Host RPM only (`FORMULA` + explicit `%files`); stale `debian.dom0/` | `base-config`: host+vm RPM + `debian/`; `dom0-virtual-machines`: host RPM only, 83 explicit `%files` |
| Subject prefixes | 30.7% lowercase (`tests:`, `ci:`, `proxy:`) | 71.0% lowercase (`ci:`, `split_ssh:`, `split_gpg:`) | 0–25% (plain capitalized imperatives dominate) | 12.5% (plain capitalized imperatives) | 5.5% in `dom0-virtual-machines` (plain capitalized imperatives) |
| PR words (med / p75, merged) | 29 / 57.5 (`n=51`) | 0 / 2.5 (`n=3`) | 3–12 / 9–44 (`n=115`) | 8.5 / 22.5 (`n=32`) | 0–7 / 3–26 (`n=97`) |

## 3. Gaps and corrections to installed general skills

Evidence from reading all nine repositories and `QubesOS/qubes-continuous-integration` (`47b178b862`) against `/root/.omo/agent/skills/qubes-code-quality/` and `/root/.omo/agent/skills/qubes-description-quality/`.

### 3.1 `qubes-code-quality/references/repos.md` — wrong on Salt, missing 7 of 9 repos

**What is wrong or missing:**
1. The summary table and details section lump `qubes-mgmt-salt, qubes-mgmt-salt-dom0-qvm` together and claim `.pylintrc exists for the Python parts`. `qubes-mgmt-salt-dom0-qvm` has **no `.pylintrc`** (neither do `qubes-mgmt-salt-base-topd` or `qubes-mgmt-salt-dom0-update`); only `qubes-mgmt-salt` and `qubes-mgmt-salt-base` have `.pylintrc`, and CI runs no linter in any of the seven Salt repos.
2. `qubes-mgmt-salt` subject style is listed as `38 / 70; qubesctl:, components:`, reflecting legacy commits; since 2024-12-14 it is `23.5 / 56.2` (non-version `30.5 / 59.0`), mostly unprefixed capitalized imperatives (`25%` prefixed).
3. Testing instructions (`sudo qubesctl --show-output state.sls <state>`) omit `qubesctl saltutil.clear_cache && qubesctl saltutil.sync_all refresh=true`, which is required before testing changes to `_modules`, `_states`, `_grains`, `_pillar`, or `_utils`.
4. `qubes-ansible`, `qubes-ansible-collections`, `qubes-mgmt-salt-base`, `qubes-mgmt-salt-base-config`, `qubes-mgmt-salt-base-topd`, `qubes-mgmt-salt-dom0-update`, and `qubes-mgmt-salt-dom0-virtual-machines` are completely absent from `references/repos.md`.

**Proposed replacement for the `qubes-mgmt-salt` table row and Details block in `references/repos.md`:**

```markdown
| qubes-ansible | `pytest -vvv tests/qubes/` (dom0 & mgmtvm), `antsibull-docs` | `black -l80` (`.lint`, no pylint) | 80 | `tests/qubes/` | 36 / 61; 31% prefixed (`tests:`, `ci:`, `proxy:`, `qubesos:`) |
| qubes-ansible-collections | `sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci` | `yamllint .` (120), `ansible-lint`, `shellcheck -x -e SC1117` | 120 (YAML) | `tests/` | 44 / 65; 71% prefixed (`ci:`, `split_ssh:`, `split_gpg:`) |
| qubes-mgmt-salt* (7 repos) | builds only (manual `qubesctl` + `tests/tests-salt-call` in `dom0-qvm`) | none in CI (`.pylintrc` only in `qubes-mgmt-salt` and `base`) | 80 (SLS/py) | `tests/` (manual) | 24-37 / 48-60; mostly unprefixed capitalized imperatives |
```

```markdown
### qubes-ansible and qubes-ansible-collections (Ansible)
- `qubes-ansible` CI: `.lint` runs `black -l80 -v --diff --color --check --extend-exclude artifacts/ .` (no `.pylintrc`, so pylint is skipped); `r4.3:mgmt-host` and `r4.3:mgmtvm` run `coverage run ... -m pytest -vvv tests/qubes/`; `pages` builds collection docs with `antsibull-docs sphinx-init qubesos.* --use-current`. Keep `DOCUMENTATION`/`EXAMPLES`/`RETURN` YAML valid and update `Makefile`, both `rpm_spec/*.spec.in`, `debian/*.install`, and `archlinux/PKGBUILD.in` when adding plugins outside `core/plugins/{modules,module_utils}/`.
- `qubes-ansible-collections` CI: `yamllint .` (120-char max, leading `---`), `ansible-lint` (playbooks must use `collections: [qubesos.setup]` + short role names so `qubes_proxy` can ship roles by basename), `shellcheck -x -e SC1117`, and `r4.3:ansible-deploy` (`tests/test.yml`).

### qubes-mgmt-salt* (Salt — 7 repositories)
- CI builds packages only (none of the 7 repos include `common.yml`). Only `qubes-mgmt-salt` and `qubes-mgmt-salt-base` have `.pylintrc`; do not run `black` on any Salt repo (legacy Python is single-quoted, except `qubes-mgmt-salt-dom0-update/_modules/qubes_dom0_update.py` which is a double-quoted fork of upstream Salt's `yumpkg.py` using `# QUBES-DOM0` markers).
- After changing `_modules/`, `_states/`, `_grains/`, `_pillar/`, or `_utils/`, run `sudo qubesctl saltutil.clear_cache && sudo qubesctl saltutil.sync_all refresh=true` before `sudo qubesctl --dom0-only state.sls <state> test=True` (and without `test=True`).
- Every new file in a Salt repo must be added explicitly to `rpm_spec/*.spec.in` `%files`. `debian.dom0/` in `dom0-qvm`, `dom0-update`, and `dom0-virtual-machines` is legacy and not built by `.qubesbuilder`; never bump `version`, `FORMULA` version, or `debian/changelog` in PRs.
```

### 3.2 `qubes-code-quality/SKILL.md` C2.2 — too narrow on linters and risky on `black`

**What is wrong or missing:** C2.2 tells agents to run `black` and `pylint` on Python repos and does not mention `yamllint` / `ansible-lint` / `antsibull-docs` or warn against running `black` on Salt repos. Running `black -l80` on `qubes-mgmt-salt`, `base`, `base-topd`, or `dom0-qvm` rewrites hundreds of single-quoted lines into double quotes and creates massive unrelated diff noise.

**Proposed replacement for C2.2:**

> - **C2.2 Pass CI's exact checks.** Run the commands from `references/repos.md` for that repository: `black` only where CI runs it (`-l80` default including `qubes-ansible`, `-l88` in `qubes-desktop-linux-manager`; never run `black` on `qubes-manager` or `qubes-mgmt-salt*`), `pylint` where `.pylintrc` exists, `mypy` where CI runs it, `yamllint` (120 cols) + `ansible-lint` on `qubes-ansible-collections`, `antsibull-docs` on `qubes-ansible`, `shellcheck`, `ocamlformat`, `checkpatch`. No new warnings. Build without warnings. [QS] [CI]

### 3.3 `qubes-code-quality/SKILL.md` C2.5 — wrong exception family for client/Salt/Ansible repos

**What is wrong:** C2.5 says `On API-reachable paths raise qubes.exc.*, not bare ValueError.` None of the nine management repos run inside `qubesd` or import `qubes.exc`.

**Proposed replacement for the first two sentences of C2.5:**

> - **C2.5 Python as Qubes writes it.** Match the repository's error layer: raise `qubes.exc.*` inside `qubes-core-admin`, `qubesadmin.exc.*` in admin-client tools, `salt.exceptions.{SaltInvocationError,CommandExecutionError,SaltRenderError}` in Salt modules/states (`qubes-mgmt-salt*`), and `module.fail_json(msg=...)` or `QubesProxyError` in `qubes-ansible` — never bare `ValueError` on user-facing paths. Catch specific exceptions.

### 3.4 `qubes-code-quality/SKILL.md` C4.4 — missing Salt `FORMULA`/explicit `%files` and `saltutil.sync_all`

**What is missing:** C4.4 mentions `rpm_spec/*.spec*`, `debian/*.install`, and `doc/manpages/*.rst`, but misses three management-family requirements: explicit per-file `%files` lists in every Salt `.spec.in`, `FORMULA` directory declarations (`formula-files`, `pillar-files`), and `qubesctl saltutil.clear_cache && qubesctl saltutil.sync_all refresh=true` before live Salt module tests.

**Proposed addition to C4.4 (after the `rpm_spec/*.spec*` sentence):**

> In `qubes-mgmt-salt*`, list every newly added `.sls`, `.top`, `.jinja`, `.py`, or helper script explicitly in `rpm_spec/*.spec.in` `%files` (and check `FORMULA`), ignore stale `debian.dom0/` directories on `dom0-*` formulas, and run `qubesctl saltutil.clear_cache && qubesctl saltutil.sync_all refresh=true` before testing Salt module/state changes in dom0. Never bump `version`, `rel`, `FORMULA` version, or `debian/changelog` in a PR.

### 3.5 `qubes-code-quality/SKILL.md` C5.1 — slightly tight subject length for Ansible and prefix split

**What is too strict / missing:** C5.1 sets a hard `<= 60` character ceiling on commit subjects and implies prefixing is repo-wide. In `qubes-ansible` (p90 61.2, non-version 62.0) and `qubes-ansible-collections` (p90 65.0), maintainers routinely reach 61–68 chars with lowercase `area: summary` prefixes (71% in `qubes-ansible-collections`, 31% in `qubes-ansible`), whereas Salt repos use unprefixed capitalized imperatives in 75–100% of recent commits.

**Proposed replacement for the second and third sentences of C5.1:**

> The subject is imperative, with no final period, targeting `<= 60` characters (`<= 68` when a repo's `area: summary` prefix needs it, as in `qubes-ansible-collections`). Use lowercase `component: summary` only where the repo's `git log` prefixes subjects (`qubes-ansible-collections`, `qubes-ansible` `tests:`/`ci:`/`proxy:`); in `qubes-mgmt-salt*`, write a plain capitalized imperative sentence without a prefix.

### 3.6 `qubes-description-quality/SKILL.md` Section 0 & D2.2 — visible-word baseline and budget are too loose for management repos

**What is wrong / too loose:**
1. Section 0 and D2.2 cite *"merged QubesOS PRs have a median of 190 visible words and no folds"* and set a **150-word target / 250-word limit** for PR visible text. Across all 298 human-merged PRs in the nine Salt and Ansible repositories, the median is **8.0 visible words** (p75 **30.0**, non-empty median **17**; Salt median **6.0**, Ansible median **26.5**; 0/298 have folds; only 5/298 have headings). Even after keeping the required verification sentence, proof link, 4.3 clause, `Fixes` trailer, and AI disclosure line (per D1.6/D2.3), targeting 150 words produces 3–5x more visible prose than reviewers expect in these repos.
2. In `qubes-ansible-collections` PR #4 (https://github.com/QubesOS/qubes-ansible-collections/pull/4), an LLM-assisted `README.md` drew 10 separate review comments from `marmarek` asking to describe *what gets configured (final state)* rather than step-by-step instructions or development history. `qubes-description-quality` currently applies D1/D6 only to PRs, issues, replies, and cover letters, not `README.md`/doc edits.

**Proposed replacement in `qubes-description-quality/SKILL.md` D2.2 (add row/note) and D1.6:**

> In `qubes-mgmt-salt*` and `qubes-ansible*` repositories (human merged median 6–29 visible words, p75 26–58), target **40–90 visible words** (hard cap **150** for bug fixes; keep full traces folded in `<details>` as required by D2.6). Apply the same anti-narration rule to `README.md` edits: state the final configured behavior and user follow-up actions, never step-by-step playbook narration or notes from debugging the PR (`qubes-ansible-collections#4`).

### 3.7 `qubes-code-quality/SKILL.md` C1.2 & C4.3 — concrete Salt/Ansible owning-layer and commit-splitting notes

**What is missing:** C1.2's examples come from Windows C and Mirage OCaml; adding the management-family boundaries prevents recurring closed-unmerged PRs seen in our data (`dom0-qvm#39`, `base-config#11`/`#13`, `dom0-virtual-machines#63`, `qubes-ansible#35`, `qubes-ansible-collections#1`/`#4`). Also, `qubes-mgmt-salt-dom0-qvm#7` confirms `marmarek` accepts small related fixes in one PR *only* when split into separate commits, whereas `dom0-update#14` strictly forbids stripping upstream `yumpkg.py` compatibility code or omitting `# QUBES-DOM0` markers.

**Proposed addition to C1.2 (after the existing examples):**

> In Salt and Ansible repos, check the layer split before coding: `Status`/`ModuleBase` bugs belong in `qubes-mgmt-salt-base` (not `dom0-qvm`, `dom0-qvm#39`), empty-top/runner bugs belong in `qubes-mgmt-salt` (not `base-config`, `base-config#11`), package-shipped profile/autostart defaults belong in the owning RPM (not `qubes-ansible-collections`, `qubes-ansible-collections#1`, `#4`), and `qubesd`/CLI behavior belongs in `qubes-core-admin*` (not `dom0-virtual-machines#63` or `qubes-ansible#35`, `#57`). Always check minimal-template compatibility (`remote_user: root`, never `become: true`, `qubes-ansible-collections#2`) and pillar confidentiality (only `vm-config.*` and `service.*` features in `ext_pillar`, `qubes-mgmt-salt-base#17`).
