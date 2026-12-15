# qubes-mgmt-salt-base-topd

| | |
|---|---|
| Family | `management` ([family guide](../families/management.md)) |
| Languages | Python |
| Test | clear the cache and `sync_all`, then `sudo qubesctl --dom0-only top.status` and `top.enabled` |
| Lint | none in CI |
| Reuse | `TopUtils` (`_utils/toputils.py`) and `PathUtils` (`_utils/pathutils.py`) for every path conversion |
| Fixtures | none |

## 1. What it is

Salt `top` execution module (`_modules/topd.py`, virtualname `top`) and path/top resolution library (`_utils/{fileinfo,matcher,pathinfo,pathutils,toputils}.py`) that enable systemd-style `.top` drop-ins under `/srv/salt/_tops/<saltenv>/` and `/srv/pillar/_tops/<saltenv>/`. Installed in both dom0 and Salt-managed VMs, it backs `qubesctl top.{enable,disable,enabled,disabled,status,get_top}`.

## 2. Code style

- Languages: Python 3 (6 files, 2,687 lines), Salt SLS/top/conf YAML (`topd/init.{conf,sls,top}`, `pillar/topd/config.{sls,top}`; 5 files, 54 lines), `debian/qubes-mgmt-salt-base-topd.postinst`.
- Formatting: no `.pylintrc` or formatter config in repo; CI runs no linter. Code follows 4-space Python / 2-space YAML, <= 80 columns (only 3 lines > 80, max 92), single quotes almost exclusively (409 single vs 1 double), `.format()` (13 vs 0 f-strings), zero type hints (0/111 functions). Every `.py` opens with `# -*- coding: utf-8 -*-`, `# vim: set ts=4 sw=4 sts=4 et :`, `:maintainer:` RST docstring, and `from __future__ import absolute_import`.
- Salt imports & compatibility:
  - Use `from salt.utils.datastructures import (OrderedDict, DefaultOrderedDict)` (`_modules/topd.py:24`, `_utils/toputils.py:42`, commit `e07e6fd6` replacing deprecated `salt.utils.odict`).
  - Use `salt.fileclient.get_file_client(opts, pillar)`, `salt.template.compile_template(...)`, and `salt.utils.url.{parse,validate,create}` (`_modules/topd.py:130, 158`, `_utils/pathutils.py:415-456`).
- Errors & logging: raise `salt.exceptions.SaltRenderError` on invalid top structure or unresolvable paths (`_modules/topd.py:185, 301`, `_utils/pathutils.py:418`). Log with `log = logging.getLogger(__name__)` (`log.debug`/`info`/`error`). Return `PrintableDict` or `DefaultOrderedDict(list)` from CLI-facing `TopUtils.{enable,disable}` (`_utils/toputils.py:625, 709`).
- Path handling & helpers to reuse:
  - Reuse `TopUtils` (`_utils/toputils.py:149`) and `PathUtils` (`_utils/pathutils.py:92`) for all `saltenv`/`relpath`/`toppath`/`salt_path` conversions.
  - Guard `_tops/` prefix matching with `self.topd_directory + os.sep` (`_utils/toputils.py:331-334`, commits `3b2fbf63`, `bc060b2d`) so directory names merely starting with `_tops` (e.g. `_tops_foo/`) or containing `_tops/` mid-path are not mis-sliced.
  - Deduplicate enabled symlink targets via `enabled_realpaths = [info.realpath for info in enabled]` in `TopUtils.disabled()` (`_utils/toputils.py:555-586`, commit `1c4faef8`).

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): builds only (`r4.3/gitlab-{base,host,vm}.yml`). No automated test suite or linter job.
- Manual verification in a scratch dom0 (clear cache and sync after editing `_modules/` or `_utils/`):
  ```sh
  sudo qubesctl saltutil.clear_cache
  sudo qubesctl saltutil.sync_all refresh=true
  sudo qubesctl --dom0-only top.status
  sudo qubesctl --dom0-only top.enabled
  sudo qubesctl --dom0-only top.disabled
  sudo qubesctl --dom0-only state.show_top
  ```

## 4. Packaging

- Targets (`.qubesbuilder`): host RPM, VM RPM (`rpm_spec/qubes-mgmt-salt-base-topd.spec.in`), VM Deb (`debian/`).
- Build system: `Makefile` includes `Makefile.vars` (from `FORMULA`: `formula-files: topd _modules _utils`, `pillar-files: pillar`) and `Makefile.install` from `qubes-mgmt-salt`.
- Manifests: `rpm_spec/qubes-mgmt-salt-base-topd.spec.in:46-66` lists every `.py*`, `.sls`, `.top`, and `.conf` file explicitly under `/srv/salt/_modules`, `/srv/salt/_utils`, `/srv/salt/topd`, and `/srv/pillar/topd`. `%post` runs `salt-call --local saltutil.clear_cache`, `saltutil.sync_all refresh=true`, and enables `topd` and `topd.config`.
- Versions: `version` (`4.3.4`), `FORMULA` (`version:`), and `debian/changelog` are bumped only by `marmarek` (`2faac0e`, `887f01c`). Do not bump them in PRs.

## 5. Commits

- Window: `git log --since=2024-12-14 --no-merges` has 9 commits (0 excluded; 4 version bumps, 5 code/packaging; 0 merges). Authors: Marek Marczykowski-Górecki (5), Zaz Brown (2), Ben Grande (1), Rohit Yadav (1).
- Subject length: median 37 chars, p90 55.4, max 65 (non-version: median 51, p90 60.2). 0/9 end with a period.
- Prefixes: 1/9 (11.1%) prefixed (`fix:`); maintainers use plain capitalized imperative sentences (`Disregard enabled tops from the disabled ones`, `Fix odict deprecation warnings by using salt.utils.datastructures`).
- Bodies & trailers: 5/9 (55.6%) have bodies explaining the edge case and bug; issue refs use `Resolves QubesOS/qubes-issues#N` or `Fixes #N`; 0 `Signed-off-by`; 9/9 GPG-signed; median 3 files/commit.

## 6. PR descriptions

- Human merged PRs (`n=15`; 0 excluded): median **3** visible words, p75 **9.5**, p90 **51.6**, max 72; 6/15 empty (non-empty median **6**, p75 **42.0**).
- Structure: 0/15 use `<details>` folds, 1/15 uses a heading (`### Description`), 7/15 link an issue (2 with `Fixes`/`Resolves`), 2/15 mention testing (including openQA `system_tests-tests-qubes.tests.integ.salt.log`).
- Real examples:
  - https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/17 (58w, `ben-grande`): *"The listed top infos are duplicated depending on how you evaluate it."* + 2-sentence explanation.
  - https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/14 (72w, `zaz`): 1-line problem summary + 2 numbered path-splitting bugs + `Fixes #9949`.
  - https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/13 (5w, `marmarek`): *"Avoid SyntaxWarning"* + `QubesOS/qubes-issues#9402`.
- Closed-unmerged (`n=1`): #4 (obsolete Travis Xenial tweak).

## 7. What reviewers ask for

Primary reviewers: `marmarek` (15 comments/reviews), `ben-grande` (11). Recurring requests:
- **Uniform Salt imports:** do not mix `collections.OrderedDict` and `salt.utils.datastructures.DefaultOrderedDict` — *"better to only use `salt.utils.datastructures` in this case, for uniformity"* (https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/16).
- **Simple, idiomatic Python & bounded error output:** use `str.split(sep, maxsplit=1)` instead of split+rejoin — *"Instead of join, maybe pass `1` as a second parameter to split ('maxsplit')?"* (https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/14); bound diagnostic dumps — *"Full json dump of the top file won't be very readable... maybe limit it somehow"* (https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/15).
- **OpenQA verification:** Salt integration tests run under `openqa-tests-qubesos` (`system_tests-tests-qubes.tests.integ.salt.log`, https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/16).
- **Rejection / rework signals:** inconsistent import sources across `_utils/*.py`, dumping unbounded JSON in error messages, or splitting `_tops/` paths without `maxsplit=1`.

## 8. Avoid

- Do not use deprecated `salt.utils.odict`; import `OrderedDict`/`DefaultOrderedDict` from `salt.utils.datastructures`.
- Do not split or strip `_tops` without `os.sep` (`_utils/toputils.py:331`), or forget symlink `realpath` deduplication when enumerating disabled tops.
- Do not reformat untouched files with `black` (repo is single-quoted and has no formatter in CI).
- Do not add Python or SLS files without listing them in `rpm_spec/qubes-mgmt-salt-base-topd.spec.in` `%files`.
- Do not bump `version`, `FORMULA` version, or `debian/changelog` in PRs.

## 9. Sources

- Commit read: `2faac0e0b4a00604f9bc3098b2f1b2b2dc9b4246` (`main`, https://github.com/QubesOS/qubes-mgmt-salt-base-topd/commit/2faac0e0b4a00604f9bc3098b2f1b2b2dc9b4246).
- Computed data: `data/code_metrics.json`, `data/git_commits.json`, `data/packaging_ci_summary.csv`, .
- CI templates: `QubesOS/qubes-continuous-integration` (`r4.3/gitlab-{base,host,vm}.yml`, commit `47b178b862`).
