# qubes-seabios

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c seabios -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

RPM packaging repository for `seabios` and `seavgabios` firmware binaries (`Epoch: 1000`) used by Xen HVM domains in Qubes OS dom0 (R4.1 and R4.2). It packages upstream SeaBIOS with 14 `config.*` targets (5 BIOS variants + 9 SeaVGABIOS variants) and 2 Windows workaround patches. See the [family guide](../families/packaging-system.md) for shared RPM packaging norms.

## 2. Code style

- **Spec (`seabios.spec.in`):** Fedora-derived 164-line spec using `%setup -q` + `%autopatch -p1` (`lines 89-90`), `%define _lto_cflags %{nil}` (`line 93`), and a reusable `build_bios()` shell function (`lines 97-118`, 4-space indent) cross-compiling with `x86_64-linux-gnu-*` (`lines 106-114`) and `PYTHON=python3` (`line 105`).
- **Config files (`config.seabios-*`, `config.vga-*`, `config.csm`, `config.coreboot`):** Minimal Kconfig fragments fed into `make oldnoconfig V=1` (`seabios.spec.in:101`).
- **Patches (`Patch0001`, `Patch0003`):** Four-digit zero-padded `git format-patch` files (`seabios.spec.in:16-17`).
- **Source verification:** `.qubesbuilder:7-8` verifies `seabios-@VERSION@.tar.gz` via `.sha512`; `Makefile:20-24` mirrors this with `.UNTRUSTED` staging and `sha512sum --status -c`.

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.1/` (`gitlab-base.yml`, `gitlab-dom0.yml`) and `r4.2/` (`gitlab-base.yml`, `gitlab-host.yml`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c seabios -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `seabios.spec` for `host/rpm` (`Buildarch: noarch` when cross-compiling on Fedora, `spec.in:39`).
- `version` (`1.16.2`), `rel` (`1`), `Epoch: 1000` (`spec.in:6-8`); `%changelog` uses `@CHANGELOG@` (`spec.in:164`). Maintainers (`marmarek`, `fepitre`) handle version updates.

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`17` human commits, last commit 2023-07-04; 11 `Marek Marczykowski-Górecki`, 5 `Frédéric Pierret (fepitre)`, 1 `Demi Marie Obenour`):
- **Subject length:** median 24 chars, p90 32, max 55, 0 over 60.
- **Prefixes:** 3/17 (17.6%) prefixed (`.qubesbuilder:`, `rpm:`, `travis:`). Unprefixed subjects use sentence case (`Update to 1.16.2`, `Use @VERSION@ tag in URL`).
- **Bodies & trailers:** 5/17 (29.4%) have a body (median 2 lines); 1 `Fixes QubesOS/qubes-issues#N`, 1 `Signed-off-by`. Median 1 file changed.

## 6. PR descriptions

From all 6 PRs (6 merged human: 3 `fepitre`, 2 `marmarek`, 1 `DemiMarie`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 8.5 visible words, p75 27, max 75; 1/6 empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#1](https://github.com/QubesOS/qubes-seabios/pull/1) (`marmarek`, 75w): cites the upstream QEMU commit that disabled `ATA_DMA` and why Qubes re-enables it.
  - [#3](https://github.com/QubesOS/qubes-seabios/pull/3) (`fepitre`, 9w): two-bullet summary (`Use .spec.in`, `Refactor Makefile`) + `QubesOS/qubes-issues#6982`.

## 7. What reviewers ask for

No review comments across the 6 PRs; cite upstream QEMU/SeaBIOS commits when overriding config options ([#1](https://github.com/QubesOS/qubes-seabios/pull/1)) and keep all 14 `config.*` targets building cleanly.

## 8. Avoid

- Re-enabling LTO in `%build` (`%define _lto_cflags %{nil}` in `seabios.spec.in:93` is required for firmware linking) or lowering `Epoch: 1000`.
- Hardcoding a literal version in `.qubesbuilder:7-8` instead of `@VERSION@` (explicitly fixed in commit history).
- Dropping `Patch0001`/`Patch0003` without verifying Windows S4 resume and VGA mode ordering.

## 9. Sources

- Commit read: `be587ae88f86` (`main`, 2023-07-04)
- PR dataset:  (6 PRs; 6 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-seabios
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.1/`, `r4.2/` `gitlab-{base,dom0,host}.yml`)
