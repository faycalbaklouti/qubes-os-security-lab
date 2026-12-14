# Per-repository practice: the commands CI runs, test layout, commit style

Read from the lab clones (`/srv/qubes-lab/repos/<repo>` on the lab host, upstream default branch `origin/main` or `origin/master`, 14 Dec 2026 10:14 UTC) and from the shared CI templates in https://github.com/QubesOS/qubes-continuous-integration. Before you rely on a line here, check it against the repository's current `.gitlab-ci.yml`. Templates change.

Commit statistics cover the last 300 non-merge commits of the default branch. "Prefixed" counts subjects shaped like `component: summary`.

## Shared CI jobs (QubesOS/*)

The `.lint` job (`common.yml`) runs black on `${DIR:-.}` and, when a `.pylintrc` exists and `SKIP_PYLINT` isn't 1, pylint:

    black -l80 -v --diff --color --check --extend-exclude artifacts/ ${DIR:-.}
    pylint-3 $PYLINT_ARGS --ignore=artifacts ${DIR:-.}

`BLACK_ARGS` defaults to `-l80`. A repository's `lint:` or `checks:black:` job may override it. The `.shellcheck` job runs `shellcheck -x -e SC1117` on every shell script git tracks. Build and openQA jobs come from `r4.3/` or `devel/` `gitlab-*.yml`. A red `checks:*` job on `main` with the same messages isn't caused by your change (see SKILL C4.6).

Run the same tools locally on the branch and on `main`, with the versions Fedora ships (CI installs pylint unpinned).

## Summary

| Repository | Tests (CI command) | Lint / format | Line length | Tests live in | Subject style (median / p90 chars) |
|---|---|---|---|---|---|
| qubes-core-admin | `./run-tests` | black on `qubes/`, pylint, mypy | 80 | `qubes/tests/` (+ `tests/`) | 47 / 62; prefix in half (`tests:`, `vm:`, `storage/reflink:`, `api/admin:`) |
| qubes-core-admin-client | `python3 -m build --no-isolation`, `xvfb-run ./run-tests` | pylint, ruff config | 80 | `qubesadmin/tests/` | 38 / 58; `doc:`, `tests:`, `qvm-template:` |
| qubes-core-admin-linux | `./run-tests.sh` | black + pylint on `vmupdate/`, mypy | 80 | `vmupdate/tests/` | 37 / 60; mostly prefixed (`vmupdate:`, `qubes-vm-update:`) |
| qubes-core-agent-linux | `./run-tests`, `shellcheck -e SC1117` | shellcheck | 80 | `qubesagent/test_*.py` | 44 / 67; `archlinux:`, `rpm:`, `network:` |
| qubes-core-qrexec | `xvfb-run ./run-tests`, `./run-vim-tests`, `make -C fuzz test` | black + pylint on `qrexec/` | 80 | `qrexec/tests/`, `fuzz/` | 43 / 57; `tests:`, `qrexec-client:`, `daemon:` |
| qubes-core-qubesdb | builds only | none | 80 (C) | `fuzz/` | 32 / 55; `daemon:`, `client:`, `windows:` |
| qubes-gui-daemon | builds only | black on `qubesguidaemon/` | 80 | `qubesguidaemon/tests/` | 36 / 58; `xside:`, `q-dev:`, `pulse:` |
| qubes-gui-agent-linux | builds, openQA | none in repo CI | 80 (C) | none | 37 / 61; `vmside:`, `pipewire:`, `rpm:` |
| qubes-linux-utils | unittest on `imgconverter`, `make -C qrexec-lib check`, `gptfixer/test.sh` | none | 80 | `imgconverter/`, `qrexec-lib/` | 34 / 55; `debian:`, `initramfs:`, `qrexec-lib/pack:` |
| qubes-desktop-linux-manager | `xvfb-run ./run-tests.sh` (pytest) | `checks:black` `-l88`, pylint `--rcfile=.pylintrc`, mypy | 88 | `qubes_config/tests/`, `qui/tests/`, `qui/updater/tests/` | 40 / 55; `updater:`, `q-dev:` |
| qubes-manager | `make ui res`, `xvfb-run ./run-tests.sh`, screenshot job | pylint (`.pylintrc` max 88; no black in CI) | 88 | `qubesmanager/tests/` | 40 / 56; mostly plain sentences |
| qubes-desktop-linux-common | `python3 -m pylint qubesappmenus`, unittest | pylint | 80 | `qubesappmenus/tests.py` | 34 / 62; `appmenus:`, `tests:` |
| qubes-app-linux-usb-proxy | builds, openQA | mypy on `qubesusbproxy` | 80 | `qubesusbproxy/tests.py` | 30 / 55; `q-dev:` |
| qubes-mgmt-salt | builds only | none in repo CI | 80 | `tests/` (repo scripts; `tests/tests-salt-call` in `dom0-qvm`) | 38 / 70; `qubesctl:`, `components:` |
| qubes-builderv2 | `./run-tests.sh`, `pytest-3` jobs, component builds | `lint` (black `-l80` on `qubesbuilder`), mypy, `shellcheck -x -e SC1117` | 80 | `tests/` | the lab clone is shallow (1 commit), so check upstream `git log` |
| qubes-vmm-xen | builds, openQA | none | n/a (patches) | none | 23 / 47; `rpm:`, `archlinux:`, "Apply XSA-N patches" (maintainer) |
| qubes-linux-kernel | builds, openQA | none | n/a (patches) | none | 23 / 52; "Apply XSA-N patch", "version X" |
| qubes-core-agent-windows, qubes-gui-agent-windows | Windows builds (`gitlab-host-qwt.yml`) | none | 80, CRLF | `test/` (gui) | 33-37 / 50-57; `qrexec-agent:`, `gui-agent:`, Signed-off-by common |
| qubes-anaconda-addon | builds only | none | 80 | none | 34 / 53; plain sentences |
| mirage/qubes-mirage-firewall | GitHub: reproducible Docker/Podman build hash, `ocamlformat` | `ocamlformat` version from `.ocamlformat` (0.27.0, `profile = conventional`) | ocamlformat | `test/` | squash merges use the PR title |
| Whonix/whonix-firewall | GitHub: `tests/test_firewall_dry_run.sh` | none | n/a | `tests/` | 24 / 61; `ci:`, `whonix-firewall-restarter:` |

## Details and maintainer notes

### qubes-core-admin (dom0 qubesd)
- CI: `PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes`; `PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests` (needs a qubes-core-qrexec checkout and `libqubes-pure` from qubes-linux-utils); `mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ --junit-xml mypy.xml qubes`; `lint` (black `-l80` on `qubes`, pylint skipped there).
- In dom0: `sudo -E python3 -m qubes.tests.run -v qubes.tests.<module>` (integration tests only on a test machine: they remove `test-*` qubes).
- Tests: one module per area (`qubes/tests/vm/qubesvm.py`, `api_admin.py`, `devices_pci.py`, `firewall.py`, `backup.py`); integration tests under `qubes/tests/integ/`. Extend the existing test helpers and mocks instead of adding workarounds to production code (marmarek).
- Reviewers: marmarek, ben-grande. ben asked for tests-first commit splits (#1006) and to keep his commits intact (#1005); marmarek prefers one function that does the job over extra passes (#999), `qubes.exc.*` exceptions, and loading code without micro-optimisations.
- Commit body ends with `Fixes QubesOS/qubes-issues#N` (21 of 300) or `For: <url>` (ben).

### qubes-core-admin-client (qvm-* tools, qubesadmin)
- CI: `pip3 install --group=dev .`; `PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`; `python3 -m build --no-isolation`; `xvfb-run ./run-tests` (unittest discover in `qubesadmin/tests`, `ENABLE_SLOW_TESTS=1`).
- `pyproject.toml` has `[tool.ruff] line-length = 80` (with `[tool.ruff.lint] select = ["ANN", "RUF045", "E501"]`, requiring type annotations on non-test `qubesadmin/` functions) and black in the dev group. Tests mock the Admin API by filling `self.app.expected_calls[...]` on the test app from `qubesadmin/tests/__init__.py`.
- Tool manpages live in `doc/manpages/*.rst`; a changed option changes its manpage in the same commit.

### qubes-core-admin-linux (qubes-dom0-update, vmupdate)
- CI: `lint` (black + pylint on `vmupdate`); `mypy ... vmupdate`; `PYTHONPATH=~/core-admin-client ./run-tests.sh` (pytest, `vmupdate/tests/`).
- marmarek wants one design for the dom0-update signature issues (export the enabled repos' keys to a keyring that `qubes-receive-updates` uses and that is removed afterwards, #254) and initramfs changes that also work for the signed UKI no-hostonly build (#255).

### qubes-core-agent-linux (qrexec services and agent scripts in qubes)
- CI: `./run-tests` (builds `qubes-rpc`, then `python3 -m coverage run -m unittest discover -p 'test_*.py' -v`), and `shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`.
- Many scripts are shell: keep POSIX `sh` where the file uses it, and keep both `rpm_spec/*.spec.in` and `debian/*.install` in step when adding files. Code here runs in every template (Fedora, Debian, Arch): test on at least one Fedora and one Debian template.

### qubes-core-qrexec (qrexec daemon, agent, policy)
- CI: `xvfb-run ./run-tests` (pytest plus C tests; `USE_ASAN=1 ./run-tests` builds the C parts with `-fsanitize=address,undefined`), `env TERM=dumb ./run-vim-tests`, `make -C fuzz test`, `lint` (black `-l80` + pylint on `qrexec`).
- Wire structs and limits live in `libqrexec/qrexec.h`; reuse them. Policy behaviour changes get tests next to `qrexec/tests/policy/parser.py`. Keep within known limits (about 20 parallel calls per qube in tests).

### qubes-core-qubesdb (QubesDB daemon and client)
- CI builds only (r4.3 host, VM and Windows). Build locally with `make all`; to build the fuzz target, pass `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz` (plain `make -C fuzz` fails to link because `db-daemon_fuzzer.c` has no `main()`).
- marmarek: initializer at the declaration instead of `memset` (#86). The daemon reconnect logic has prior art in core-qubesdb#84.

### qubes-gui-daemon (dom0 GUI)
- CI: `lint` with `DIR=qubesguidaemon` (black `-l80`); the C daemon is checked by building. Its Makefiles already compile with `-Wall -Wextra -Werror`, so a local `make` must stay warning-free.
- Subjects use `xside:` for `gui-daemon/xside.c`. GUI changes need a real full-screen dom0 screenshot.

### qubes-gui-agent-linux (GUI agent in qubes)
- CI: builds and openQA (`gitlab-host-vm-openqa.yml`). Test in a Fedora and a Debian template. Prefixes `vmside:`, `pipewire:`, `rpm:`.

### qubes-linux-utils (qrexec-lib, udev, initramfs, imgconverter)
- CI: `python3 -m coverage run -m unittest discover -v imgconverter -p test.py`; `CFLAGS="--coverage -DCOVERAGE" LDFLAGS="--coverage" make -C qrexec-lib check NO_REBUILD_TABLE=1` (or `make -C qrexec-lib check NO_REBUILD_TABLE=1` without coverage; omitting `LDFLAGS="--coverage"` fails to link with `-Wl,--no-undefined`); `gptfixer/test.sh`.
- A new `libqubes-pure` symbol may need the Debian dependency generator adjusted too (commit `caf6beb`).

### qubes-desktop-linux-manager (qui widgets, Global Config, updater)
- CI: `PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run ./run-tests.sh`; `PYTHONPATH=~/core-admin-client:~/core-qrexec python3 -m pylint --rcfile=.pylintrc qui qubes_config`; `mypy`; `checks:black` with `-l88 -v --diff --color --check`; screenshot job.
- marmarta reviews: test on a real Qubes OS system with a screenshot, check that existing notifications still work (#362), look for the one-line fix first, and no micro-optimisations (#364).

### qubes-manager (Qube Manager, settings, backup GUI)
- CI: `PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager`; `make ui && make res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh`; `python3 -m pytest -vv qubesmanager/tests/test_screenshots.py` (screenshot artifacts).
- `.pylintrc` sets `max-line-length=88`. CI does not run `black` (`BLACK_ARGS` in `checks:tests` is unused and `common.yml` is not included), and many files use single-quoted style; keep lines `<= 88` and match surrounding style instead of reformatting untouched lines with `black`. No `ctypes` (#484).

### qubes-desktop-linux-common (appmenus)
- CI: `PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter python3 -m pylint qubesappmenus`; `PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter python3 -m coverage run -m unittest -v qubesappmenus.tests`.

### qubes-app-linux-usb-proxy
- CI: `mypy --install-types --non-interactive --ignore-missing-imports --junit-xml mypy.xml qubesusbproxy`, builds, openQA. Subjects `q-dev: ...`.

### qubes-mgmt-salt, qubes-mgmt-salt-dom0-qvm (Salt)
- CI builds only. Test a state with `sudo qubesctl --show-output state.sls <state>` (and `test=True`) in a scratch dom0. `.pylintrc` exists for the Python parts.

### qubes-builderv2
- CI: `lint` (`black -l80` on `qubesbuilder`), `mypy --install-types --non-interactive --junit-xml mypy.xml qubesbuilder`, `shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`, `pytest-3 $PYTEST_ARGS $PYTEST_TARGETS` (local runner `./run-tests.sh`, tests in `tests/`, `tests/builder-ci.yml`), and component builds with `./qb ... package all`. `pyproject.toml` sets black `line-length = 80`.

### qubes-vmm-xen, qubes-linux-kernel (packaging)
- These carry patch files and spec changes. marmarek applies XSA patches himself, DoS-only XSAs go through stable updates, and unsupported features (xenstore live update) are out (#227, #229, #1427). PRs here are for packaging bugs that users hit (for example linux-kernel#1422).

### qubes-core-agent-windows, qubes-gui-agent-windows (Qubes Windows Tools)
- Reviewer: omeg (Rafał Wojdyła). CRLF line endings, Hungarian notation, `win_perror()` for errors, constants from the protocol headers (`NUM_PAGES`), checks where input enters (`HandleKeypress()`), explicit tools over extension blocklists (#15, #16, #20, #21). Commits often carry `Signed-off-by:` from omeg; ours don't need one.
- Build: Visual Studio 2022 via `vs2022/` solutions; CI uses `gitlab-host-qwt.yml`.

### mirage/qubes-mirage-firewall (and Mirage OCaml libraries / palainp's unikernels)
- CI (GitHub Actions): `./build-with.sh docker` and `./build-with.sh podman` check that `dist/qubes-firewall.xen` matches `qubes-firewall.sha256`, so a code-changing PR must update `qubes-firewall.sha256` to its new deterministic hash (and verify both builds reproduce it). `.github/workflows/format.yml` auto-formats on `push` (not `pull_request`), so run `git ls-files '*.ml' '*.mli' | xargs opam exec -- ocamlformat --inplace` locally with the exact version pinned in `.ocamlformat` (`0.27.0`) and verify no diff remains. Integration harness lives in `test/test.sh`.
- Standard Mirage OCaml libraries (`mirage-qubes`, `mirage-net-xen`) build and test with `dune build` and `dune runtest`; fix library bugs in the owning library instead of working around them in `qubes-mirage-firewall`.
- palainp: issue first, wait for a reaction, and look for the existing ecosystem helper (Randomconv in mirage-tcpip, mnet's fix) before writing our own (#241). Keep unresolved TODOs. No behaviour changes outside the issue (#13).
- Squash merges use the PR title as the commit subject, so keep the summary before `[<kind>:<priority>]` (AGENTS.md 7b, C5.1) clean and imperative, and never put the tag in commit messages.

### Whonix/whonix-firewall (and other Whonix/Kicksecure repos)
- CI (GitHub Actions): `sudo --preserve-env=CI ./tests/test_firewall_dry_run.sh ./test-output` (note `local-firewall-tests.yml` is gated by `vars.CI_ENABLED_ORG_AI_ASSISTED == 'true'`, so run it locally and test live in a Whonix qube; also check `tests/test_reloadfirewall_errexit.sh` and `usr/share/whonix-ws-firewall/unit_tests/stream_isolation_test`).
- Whonix/Kicksecure mandates AI disclosure under the same policy text as Qubes (`Policy_On_Artificial_Intelligence`; non-disclosure risks deprioritization or a ban) and requires agreement to `CONTRIBUTING.md`. Shared packages live in `Kicksecure/*` rather than `Whonix/*`; patch the owning upstream repo. Discuss major changes on the forums first.
