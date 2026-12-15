# qubes-vmm-xen-stubdom-legacy

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | C |
| Test | `./qb -c vmm-xen-stubdom-legacy -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Legacy Mini-OS/Xen 4.13-based HVM stubdomain package (`xen-hvm-stubdom-legacy`), shipping `ioemu-stubdom.gz`, `xenstore-stubdom.gz`, and `pv-grub*.gz`. Modern Qubes OS uses `qubes-vmm-xen-stubdom-linux`; this repository is in maintenance-only/legacy status with zero human commits since August 2022. See the [family guide](../families/packaging-system.md) for shared packaging norms.

## 2. Code style

- **Bundled C code (`stubdom-dhcp/dhcpserver.c`, `stubdom-dhcp/net_lwip.c`):** Mixed legacy C style (`dhcpserver.c` mixes 2-space and tab indentation with same-line braces at `dhcpserver.c:47,54`; `net_lwip.c` uses 4-space indentation with next-line braces at `net_lwip.c:28-29`). Any touch to `stubdom-dhcp/` should match the file being edited and carefully bounds-check untrusted guest DHCP options (`DHCP_OPTIONS_LEN 96U`, `dhcpserver.c:1`).
- **Patches (`patch-*.patch`):** 22 out-of-tree patches declared in `xen-hvm-stubdom-legacy.spec.in:32-56` across numeric bands (`600+` compile/passthrough/Mini-OS fixes, `800+` stubdom vchan, `1000+` Qubes no-downloads/GUI/DHCP).
- **Spec (`xen-hvm-stubdom-legacy.spec.in`):** Builds against Python 2 (`PYTHON="/usr/bin/python2"`, `spec.in:119`) and strips `-fstack-protector-strong` / `-m64` for Mini-OS/32-bit `pv-grub` (`spec.in:148,160`).
- **Source verification:** `.qubesbuilder:11-43` verifies 4 tarballs via GPG (`*.asc`) and 8 legacy tarballs via `.sha256` files; `Makefile:52-62` mirrors this with `.UNTRUSTED` staging and `gpgv`/`sha256sum`.

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI still points to `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`) with `VERBOSE: 0` (`.gitlab-ci.yml:1-13`)—not updated to R4.3 or `devel`.
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c vmm-xen-stubdom-legacy -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-10` builds `xen-hvm-stubdom-legacy.spec` for `host/rpm` and bundles 4 git submodules (`gui-common`, `core-vchan-xen`, `gui-agent-xen-hvm-stubdom`, `stubdom-dhcp`).
- `Epoch: 2001` (`spec.in:7`), `Version: @VERSION@`, `Release: @REL@%{?dist}` (`spec.in:5-6`), `%changelog` uses `@CHANGELOG@` (`spec.in:205`). Maintainers (`marmarek`, `fepitre`) bump `version`/`rel`.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 human commits** (1 excluded AI-assisted `Add README` commit `b45c86f2`).
From all-time history (`22` human commits, last human commit 2022-08-08; 14 by `Frédéric Pierret (fepitre)`, 7 by `Marek Marczykowski-Górecki`, 1 by `Demi Marie Obenour`):
- **Subject length:** median 25.5 chars (31 non-bump), p90 42, max 43, 0 over 60, 0 trailing periods.
- **Prefixes:** 10/22 (45.5%) prefixed (`Makefile:`, `travis:`, `rpm:`, `gitlab-ci:`, `gitmodules:`), lowercase after colon.
- **Bodies & trailers:** 5/22 (22.7%) have a body (median 2 lines); 2 bare `QubesOS/qubes-issues#N`. Median 1 file changed; 0 fixups.

## 6. PR descriptions

From all 7 PRs (6 merged human, 0 closed-unmerged; 1 excluded AI-assisted README [#7](https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy/pull/7)):
- **Length:** Median 2 visible words, p75 10, max 27; 3/6 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#2](https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy/pull/2) (`fepitre`, 12w): two-bullet summary of the gcc10 fix, disabled vtpm build, and `qubes-issues#5763`.
  - [#5](https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy/pull/5) (`DemiMarie`, 27w): short rationale for switching from `wget` to `curl`.

## 7. What reviewers ask for

- **Keep CI log size bounded:** "`VERBOSE=0` was necessary" ([#3](https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy/pull/3), `marmarek` requesting changes when `VERBOSE=0` was dropped).

## 8. Avoid

- Submitting feature work or non-critical refactors to this legacy R4.1/R4.2-era package; active HVM stubdomain work belongs in `qubes-vmm-xen-stubdom-linux`.
- Allowing network downloads during build (`Patch1002: patch-xen-no-downloads.patch`) or switching SHA-256 verification back to SHA-1 (`be3d108f`).
- Bumping `version` or `rel` in non-release PRs.

## 9. Sources

- Commit read: `63ae2dadc418` (`main`, 2026-11-10)
- PR dataset:  (7 PRs; 6 merged human; 1 AI-assisted excluded)
- Upstream repo: https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
