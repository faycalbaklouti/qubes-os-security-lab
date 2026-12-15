# qubes-lorax-templates

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c lorax-templates -d host-fc41 package fetch prep build`, then build an ISO and boot the BIOS and UEFI menus |
| Lint | none in CI |
| Reuse | the existing Mako templates and GRUB entries |
| Fixtures | none |

## 1. What it is

Lorax Mako templates (`templates/*.tmpl`) and installer boot/runtime configuration files (`templates/config_files/*`) that build the Qubes OS installation ISO runtime image and GRUB2/Xen boot menus. Synced from Fedora's `lorax-templates-generic` (`41.3-2.fc41`, `92d1891a`), it ships as the `noarch` RPM `lorax-templates-qubes`.

## 2. Code style

- Layout: 65 files total; active Qubes customizations live in `templates/{x86,efi,runtime-install,runtime-postinstall,runtime-cleanup}.tmpl` and `templates/config_files/x86/grub2-{bios,efi}{,-entry}.cfg` plus `templates/config_files/common/NetworkManager.state`. Non-x86 trees (`aarch64`, `ppc`, `s390`, `sparc`) and `templates/live/` are carried from upstream Fedora and rarely edited.
- Marking Qubes changes: wrap Qubes-specific blocks in `## BEGIN QUBES SPECIFIC PART` / `## END QUBES SPECIFIC PART` (`x86.tmpl:33-60,71-86,125-172`, `efi.tmpl:12-35`, `runtime-postinstall.tmpl:82-90`) or `## BEGIN QUBES OS SPECIFIC PART` (`runtime-install.tmpl:19-22,70-72,102-109,155-157,167-170`) so upstream Fedora rebases stay easy to diff.
- BIOS/UEFI menu symmetry: `templates/config_files/x86/grub2-bios.cfg` and `grub2-efi.cfg` are byte-for-byte identical, as are `grub2-bios-entry.cfg` and `grub2-efi-entry.cfg`; update both together (`cb597213`, `7fa0e7c5`). Both boot Xen with `multiboot2 @XENPATH@` + `module2` and include the hidden `QUBES_OEM` kickstart block.
- `tmplparser` constraint: `runtime-install.tmpl` is also parsed by `tmplparser`, which turns `--except` into plain `--exclude`; keep exclusions narrow (e.g. `--except alsa*-firmware`, not `--except alsa*`, `runtime-install.tmpl:40`, `92d1891a`).
- Reproducibility and openQA hooks: honor `SOURCE_DATE_EPOCH` in `x86.tmpl:137-143` and `runtime-postinstall.tmpl:8,134-136`, strip `/etc/machine-id` and caches, and sort `/etc/group` and `/etc/gshadow` with `LC_ALL=C sort` (`runtime-cleanup.tmpl:383-397`). Keep `/usr/bin/stty` for openQA (`runtime-cleanup.tmpl:122`).
- Validation and offline guarantees: `valid_label` restricts ISO volume labels to alphanumeric/`_`/`-` (`x86.tmpl:11-14`), `NetworkManager.state` sets `NetworkingEnabled=false` (`runtime-postinstall.tmpl:84`), and `efi.tmpl:13-35` builds a custom GRUB2 EFI image with `multiboot2` without `shim` (`e1cc6584`).

## 3. Tests and CI

`.gitlab-ci.yml:1-5` includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml`. CI runs RPM `prep`, `build`, `install`, and `repro` for `host-fc41`; no linter or unit tests exist in the repo or CI.

```
./qb -c lorax-templates -d host-fc41 package fetch prep build
```

Verify template changes by building a Qubes ISO via `qubes-builderv2` and booting both legacy BIOS and UEFI menus (plus `QUBES_OEM` or `kernel-latest` entries when touched).

## 4. Packaging

- RPM only (`BuildArch: noarch`, `lorax-templates-qubes.spec.in:1-45`, `.qubesbuilder:1-4` target `host`).
- Uses `Version: @VERSION@` (`4.3.0`), fixed `Release: 1%{?dist}` (no `rel`, no `Epoch`), and an empty `%changelog`.
- `%post` (`lorax-templates-qubes.spec.in:27-37`) backs up `/etc/lorax/lorax.conf` to `/etc/lorax/lorax-pre-qubes.conf` and sets `sharedir: /usr/share/lorax-qubes`.
- Only maintainers (`marmarek`: 20, `fepitre`: 1) bump `version`; PRs must not edit `version` or `%changelog`.

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, `main`): 0 commits (last commit `e0200b27`, `2024-08-19`).

- All 65 non-merge commits (0 excluded): subject median 27 chars, p90 54.6, range 13-66, 0 trailing periods.
- Prefixes: 15/65 (23.1%: `travis:`, `lorax-templates-qubes:`, `install:`, `grub:`, `ci:`, `x86:`, `templates:`, `treeinfo:`). Non-prefixed code commits use sentence-case imperatives (`29/65`); version bumps use lowercase `version 4.x.y` (`20/65`).
- Bodies and trailers: 18/65 have bodies (median 3.5 non-empty lines); trailers use bare `QubesOS/qubes-issues#N` (7/65) or `Fixes QubesOS/qubes-issues#N` (4/65). Zero fixups/reverts.
- Granularity: median 1 file per commit (2 files for paired BIOS/EFI GRUB edits; 5 files on upstream template syncs like `92d1891a`).
- Authors (all 65): Marek Marczykowski-Górecki (41), Frédéric Pierret (23), Rusty Bird (1).

## 6. PR descriptions

From 23 PRs in the dataset: 18 merged kept, 4 closed unmerged kept, 1 excluded (`#23` open by `hippalectryon-0`, `*AI-assisted*`).

- Visible words (18 merged kept): median 1.5, p75 13.5, max 114 (9 empty bodies). Maintainers (`MEMBER`, n=17): median 3. External contributors (n=1, `rustybird` `#18`): 0 words (rationale in commit message).
- Structure: plain sentences; 0/18 headings, 0/18 folds, 0/18 code blocks, 1/18 bullet list (`#19`, OEM USB stick steps); 6/18 reference issues. Longer bodies appear only for new boot features (`#1`, `#14`, `#19`).
- Examples:
  - https://github.com/QubesOS/qubes-lorax-templates/pull/19 (114 words, maintainer): `"allows using unmodified installation image to perform automated install"`.
  - https://github.com/QubesOS/qubes-lorax-templates/pull/20 (28 words, maintainer): `"Regardless of the boot mode, load both."`.
  - https://github.com/QubesOS/qubes-lorax-templates/pull/17 (15 words, maintainer): `"remove when util-linux >= 2.39.2 lands in dom0"`.
- Closed unmerged (4 kept): 3 maintainer WIP/superseded (`#2`, `#9` `"found a better way"`, `#11`); 1 external (`#22`, 119 words with `## Summary`/`## Validation`, closed without comments after noting `"No full Lorax/ISO build was run"` and overlapping `#19`'s `QUBES_OEM` design).

## 7. What reviewers ask for

Review traffic is light because 17/18 merged PRs are by `marmarek` or `fepitre`. Concrete feedback on the dataset:

- Exact identifiers and labels: contributors catch typos in boot volume labels and docs (`"Unfortunate typo: > 'QUEBS_OEM'"`, https://github.com/QubesOS/qubes-lorax-templates/pull/19).
- Real ISO builds over syntax-only checks: `#22` ran Mako parsing and `grub-script-check` without a Lorax/ISO build and was closed unmerged; `#9` was closed by the author in favor of a cleaner multi-kernel template approach (`#10`).
- Follow the [family guide](../families/installer.md) shared expectations: preserve BIOS/UEFI parity, `## BEGIN QUBES SPECIFIC PART` markers, and ISO reproducibility.

## 8. Avoid

- Editing `grub2-bios.cfg` without mirroring the change in `grub2-efi.cfg` (or vice versa), or omitting `## BEGIN QUBES SPECIFIC PART` markers around new Qubes blocks in `.tmpl` files.
- Writing broad `--except` globs in `runtime-install.tmpl` that `tmplparser` turns into unintended `--exclude` rules (`92d1891a`).
- Breaking ISO reproducibility (`SOURCE_DATE_EPOCH`, sorted group files, empty `/etc/machine-id`) or removing `/usr/bin/stty` needed by openQA (`runtime-cleanup.tmpl:122`).
- Bumping `version` or `%changelog` in a PR.

## 9. Sources

- Commit read: `e0200b277a17c29cacb399bc5f40b433d555c6b5` (`main`, 2024-08-19)
- Links: https://github.com/QubesOS/qubes-lorax-templates, https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`)
