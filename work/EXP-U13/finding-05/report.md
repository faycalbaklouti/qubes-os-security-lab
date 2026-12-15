# EXP-U13-05: `qubes-builderv2` `get-and-verify-source.py` Accepts Unsigned Tags When `--minimum-distinct-maintainers <= 0`, Example Configs Omit `git.maintainers`, and `edit-iso-dispvm.sh` Breaks on Special Characters in `WIN_PASS`

In `qubes-builderv2`, `get-and-verify-source.py` checks `len(verified_tags) < minimum_distinct_maintainers` without enforcing `minimum_distinct_maintainers >= 1`, accepting completely unsigned git annotated tags when `min-distinct-maintainers: 0` (or negative) is set without `insecure-skip-checking`. `get-and-verify-source.py` and `FetchPlugin.run()` also lack `self_upgrade.py`'s upfront empty-`maintainers` check while `example-configs/{archlinux,kali,gentoo}.yml` omit `git.maintainers`. Separately, `tools/windows/edit-iso-dispvm.sh` substitutes a random 16-character `WIN_PASS` drawn from all printable ASCII punctuation directly via `sed -i -e "s/@PASSWORD@/${WIN_PASS}/g"` into `autounattend.xml` without `sed` or XML escaping (~58.3% failure/corruption probability per run).

- **Suggested title suffix:** `[bug:low]`
- **Component:** `QubesOS/qubes-builderv2` (`12fc331b832e7384ceeba902a2af6978464857cc`)
- **Affected configuration:** Opt-in (`qubes-builderv2` configs with misconfigured `min-distinct-maintainers: 0`, `example-configs/{archlinux,kali,gentoo}.yml`, and `tools/windows/edit-iso-dispvm.sh`)
- **Attacker -> Victim / Boundary:** Defense-in-depth config validation in `fetch` + functional build failure / XML corruption in Windows ISO helper
- **Evidence tier:** Official `qubesos-ci:latest` container executing real `get-and-verify-source.py` (with real `git` + `gpg`), `xml.etree.ElementTree`, `shellcheck`, and `pytest tests/test_self_upgrade.py tests/test_objects.py` (`90 passed`)

## Root Cause

1. **Missing `minimum_distinct_maintainers >= 1` & empty-maintainers validation (`qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py:136-159, 406-415`, `qubesbuilder/plugins/fetch/__init__.py:134-173`, `example-configs/{archlinux,kali,gentoo}.yml`):**
   - When a commit has at least one annotated tag (`tags` is non-empty) whose signature fails or is absent (`len(verified_tags) == 0`), `len(verified_tags) < minimum_distinct_maintainers` evaluates `0 < 0` (`False`) whenever `minimum_distinct_maintainers <= 0`, printing `"Enough distinct tag signatures. Found 0, mandatory minimum is 0."` and succeeding without `--insecure-skip-checking`.
   - Unlike `self_upgrade.py:373`, `FetchPlugin.run()` and `get-and-verify-source.py` did not fail closed upfront before cloning when `maintainers` is empty (and `--trust-all-keys` / `--insecure-skip-checking` are unset), while `example-configs/archlinux.yml`, `kali.yml`, and `gentoo.yml` omitted `git.maintainers`.
2. **Unescaped `sed` and XML substitution (`tools/windows/edit-iso-dispvm.sh:34-36`):**
   - `WIN_PASS` samples 16 characters from a 94-character printable ASCII alphabet containing `/`, `\`, `&`, `<`, `>`, `"`, and `'`. Any `/` or trailing `\` breaks `sed`, `&` expands to `@PASSWORD@`, and `<` or `&` corrupts `autounattend.xml` (`1 - (89/94)^16 = 58.3%` chance per 16-char password).

## Minimal Fix

- Reject `minimum_distinct_maintainers < 1` (unless `insecure-skip-checking` is active) in `get-and-verify-source.py`, `FetchPlugin.run()`, and `self_upgrade.py`, and reject empty `maintainers` upfront in `get-and-verify-source.py` (unless `--trust-all-keys` or `--insecure-skip-checking` is set) and `FetchPlugin.run()`.
- Add the standard Qubes `git.maintainers` fingerprints to `example-configs/archlinux.yml`, `kali.yml`, and `gentoo.yml`.
- Replace `sed` in `tools/windows/edit-iso-dispvm.sh` with a short `python3` snippet using `xml.sax.saxutils.escape()` on `os.environ["WIN_PASS"]`.

## Verification (`pre-fix FAIL -> post-fix PASS`)

```text
$ podman run --rm --user root -v /srv/qubes-lab/runs/completion-20261212/EXP-U13:/exp:ro registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest python3 /exp/poc_f05.py --tree /exp/src/qubes-builderv2
[Case 1: unsigned annotated tag with --minimum-distinct-maintainers 0] rc=0 unsigned_tag_accepted=True
[Case 2: empty maintainers upfront rejection & example-configs] rejected_before_clone=False missing_git_maintainers=['archlinux.yml', 'kali.yml', 'gentoo.yml']
[Case 4: regression valid GPG-signed tag] rc=0 PASS=True
[Case 3: edit-iso-dispvm.sh special-char WIN_PASS] rc=1 xml_parsed_exact_match=False
OVERALL: FAIL (Case 1, Case 2, Case 3)
(exit=1)
$ git -C /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-builderv2 apply --check /srv/qubes-lab/runs/completion-20261212/EXP-U13/f05.patch
(exit=0)
$ shellcheck /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f05/tools/windows/edit-iso-dispvm.sh
(exit=0)
$ podman run --rm --user root -v /srv/qubes-lab/runs/completion-20261212/EXP-U13:/exp:ro registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest bash -c "python3 /exp/poc_f05.py --tree /exp/work_f05 && cp -a /exp/work_f05 /tmp/w5 && PYTHONPATH=/tmp/w5 pytest -q /tmp/w5/tests/test_self_upgrade.py /tmp/w5/tests/test_objects.py"
[Case 1: unsigned annotated tag with --minimum-distinct-maintainers 0] rc=1 unsigned_tag_accepted=False
[Case 2: empty maintainers upfront rejection & example-configs] rejected_before_clone=True missing_git_maintainers=[]
[Case 4: regression valid GPG-signed tag] rc=0 PASS=True
[Case 3: edit-iso-dispvm.sh special-char WIN_PASS] rc=0 xml_parsed_exact_match=True
OVERALL: PASS (all 3 source-verify/XML bugs fixed & regression clean)
........................................................................ [ 80%]
..................                                                       [100%]
=============================== warnings summary ===============================
tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:59: DeprecationWarning: Version._version is private and will be removed soon
    if self._version.pre is None:

tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:63: DeprecationWarning: Version._version is private and will be removed soon
    self._version: _Version = self._version._replace(

tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:64: DeprecationWarning: Version._version is private and will be removed soon
    pre=("-rc", self._version.pre[1])

tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:69: DeprecationWarning: Version._version is private and will be removed soon
    if self._version.post is None:

tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:73: DeprecationWarning: Version._version is private and will be removed soon
    self._version = self._version._replace(

tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:75: DeprecationWarning: Version._version is private and will be removed soon
    self._version.post[0],

tests/test_objects.py::test_component_rc
  /tmp/w5/qubesbuilder/component.py:76: DeprecationWarning: Version._version is private and will be removed soon
    str(self._version.post[1]) + match.group("post_frac"),

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
90 passed, 13 warnings in 3.33s
(exit=0)
```
