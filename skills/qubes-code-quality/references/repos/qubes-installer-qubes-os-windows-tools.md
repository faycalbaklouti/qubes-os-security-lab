# qubes-installer-qubes-os-windows-tools

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C, PowerShell |
| Test | `build.cmd` with the EWDK, then install the ISO in a Windows qube |
| Lint | none in CI |
| Reuse | the WiX component groups in `vs2022/installer/*.wxs` |
| Fixtures | none |

## 1. What it is

WiX v4 MSI and Burn bundle installer (`qubes-windows-tools-<ver>.exe`) plus dom0 RPM/ISO packaging (`qubes-windows-tools.iso`) for Qubes Windows Tools on 64-bit Windows 10/11. It packages the PV drivers, core agent, GUI agent, vchan, QubesDB, and windows-utils artifacts, and runs a small helper binary (`install-helper.exe`) and PowerShell script (`prepare-private-img.ps1`) during installation.

## 2. Code style

- Languages and layout: WiX v4 XML under `vs2022/installer/*.wxs` and `vs2022/installer-bundle/Bundle.wxs`, MSBuild projects (`installer.wixproj`, `installer-bundle.wixproj`, `vs2022/installer.sln`, `vs2022/qwt.sln`), Win32 C helper (`src/install-helper/install-helper.c`), PowerShell (`src/prepare-private-img.ps1`), batch scripts (`*.cmd`), and RPM spec (`rpm_spec/win-iso.spec.in`).
- Line endings: all `.wxs` (6/6), `.wixproj` (2/2), `.sln` (2/2), `.cmd` (5/5), `.vcxproj`/`.filters`, `iso-README.txt`, and `src/install-helper/install-helper.c` use **CRLF**. `.qubesbuilder`, `.gitlab-ci.yml`, `rpm_spec/win-iso.spec.in`, `src/prepare-private-img.ps1`, `version`, `rel`, and `*.sha256` use **LF**. Preserve each file's EOL.
- Formatting: 2-space indentation in `.wxs` and `.wixproj` (line length p90=84); 4-space indentation with Allman braces in `install-helper.c` (14 Allman vs 0 K&R, p90=74); 4-space indentation with K&R brace in `prepare-private-img.ps1`.
- Compiler flags: `vs2022/install-helper/install-helper.vcxproj` builds with `PlatformToolset=v143`, `WarningLevel=Level3`, `SDLCheck=true`, `CharacterSet=Unicode` (no `/WX`).
- WiX v4 conventions: target `WixToolset.Sdk/4.0.5` with pinned NuGet extensions (`WixToolset.{Bal,DifxApp,Iis,UI,Util}.wixext` 4.0.5) and matching `.sha256` distfile hashes. Guard default registry writes with `<RegistrySearch>` properties (`LOG_DIR_SET`, `DPF_SET`, `CoreComponents.wxs:5-48`) so upgrades keep existing user/CI config. Gate test-signing certificates and `TESTSIGNING` launch checks with `<?if $(env.TEST_SIGN) ?>` (`Package.wxs:31-48`). Keep the MSI project name free of dashes (`Bundle.wxs:22-23`).
- `install-helper.c` idioms: PascalCase functions (`ReportError`, `AddSymlinkRightToUsers`, `StopXenbusMonitor`, `ApproveTestSign`), `StringCchPrintf` + `ARRAYSIZE`, `ReportError()` showing `MessageBox(..., MB_ICONERROR)` and returning `DWORD`/`NTSTATUS`, SAL annotations on `WinMain` (`install-helper.c:167`).
- Input/environment checks: `Package.wxs:22-33` checks `HKLM\SYSTEM\CurrentControlSet\Control\SystemStartOptions` for `TESTSIGNING`; `prepare-private-img.ps1:1-8` initializes disk 1 only when `FriendlyName` is `XENSRC PVDISK` or `QEMU HARDDISK` and `PartitionStyle -eq 'RAW'`.

## 3. Tests and CI

- GitLab CI (`.gitlab-ci.yml`): includes `/devel/gitlab-base.yml` and `/devel/gitlab-host-qwt.yml` from `QubesOS/qubes-continuous-integration` (`devel:prep:sources-qwt`, `devel:build:vm-win10` on `qubes-windows` runner, `devel:build:host-qwt` on `host-fc41`, `devel:publish:repo-qwt`). No unit tests or linters run in CI.
- Local Windows build (mounted EWDK ISO, `QUBES_BUILDER` set to `qubes-builderv2`, `powershell-yaml`, parallel sibling repos per `README.md:10-20`):
  - `build.cmd [Release|Debug]` (installer only; requires other components built)
  - `build-all.cmd [Release|Debug]` (builds all 6 sibling repos then installer; aborts on component failure)
  - `vs.cmd`, `clean.cmd`, `clean-all.cmd`
- Verification: test both fresh install and upgrade on Windows 10 and Windows 11 Qubes HVMs, including unattended install via `qvm-create-windows-qube` and verifying registry settings survive upgrade.

## 4. Packaging

- `.qubesbuilder` downloads the 6 WiX 4.0.5 `.nupkg` files (SHA-256 checked), builds `vs2022/installer.sln` into `qubes-windows-tools-@VERSION@.exe` (`skip-test-sign:`), then `host.rpm` copies it into `rpm_spec/win-iso.spec.in` (`genisoimage -JR`) producing `/usr/lib/qubes/qubes-windows-tools-<ver>.<rel>.iso` and `/usr/lib/qubes/qubes-windows-tools.iso`.
- `vs2022/installer/installer.wixproj:17-38` generates `version.wxi` from `..\..\version` automatically before build.
- `version` (`4.3.0`) and `rel` (`1`) are bumped only by maintainers (`marmarek`, `omeg`) in `version X.Y.Z-R` commits; `@CHANGELOG@` is filled by builderv2. Do not bump `version` or `rel` in PRs. When adding/removing files shipped by QWT components, update the matching `*.wxs` component group (`CoreComponents.wxs`, `GuiComponents.wxs`, `PvDriversComponents.wxs`) and `Package.wxs`.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `main`): 28 human commits (2 merges; 0 excluded). Authors: Rafał Wojdyła (20), Marek Marczykowski-Górecki (8).
- Subject length: median 31.0, p90 52, max 59 chars (last 200, n=195: median 27, p90 53).
- Prefixes: rare, 2/28 (7.1%, both `ci:`; last 200: 12.3%, lowercase after colon). Unprefixed subjects are capitalized imperative sentences (22/26), except `version X.Y.Z-R` bumps (4). Zero trailing periods.
- Bodies and trailers: 2/28 have prose bodies (4–10 lines, both `marmarek`, e.g. `e942eaf`, `955a85a`), 20/28 carry only `Signed-off-by:` (all `omeg`), 6/28 empty. 28/28 (100%) OpenPGP-signed. No `Co-authored-by:` trailers. Granularity: median 1 file, p90 4 files.

## 6. PR descriptions

- Dataset (the PR export, 12 PRs: 9 human merged, 3 human closed, 0 open): human merged PRs have median 7.0 visible words, p75 13.0, max 23 (values: 0, 0, 2, 3, 7, 8, 13, 20, 23; 0 headings, 0 code blocks, 0 folds, 1/9 bullets, 5/9 issue/PR refs).
- Merged examples:
  - [PR #7](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/7) (23w, omeg): one sentence (`"can be set to 0x0f prior to installation in CI or a dev environment"`).
  - [PR #10](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/10) (7w, omeg): cross-repo `Depends on` PR URL plus `For:` issue links.
  - [PR #4](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/4) (20w, omeg): 4 short bullets plus issue link.
- Closed unmerged (3): [PR #12](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/12) (workaround made obsolete by QEMU update), [PR #5](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/5) (temporary `DO NOT MERGE` CI upload), [PR #2](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/2) (superseded MinGW WiX fragments).
- For our PRs: concise plain paragraphs, name any cross-repo `Depends on` PRs, use `[kind:priority]` title suffix, keep full install/upgrade traces folded in `<details>`, end with `Written with AI assistance.`.

## 7. What reviewers ask for

Primary reviewers are `marmarek` (4 reviews/comments) and `omeg`.
- Drop workarounds when the upstream bug is fixed: [PR #12](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/12) (`"Is it still relevant with updated QEMU?"`, `"Ok, then lest keep TRIM enabled."`).
- Verify real Win10 and Win11 installs (including openQA and unattended focus/timing): [PR #6](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/6) (`"failed with the prompt being below the installer"`), [PR #10](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/10) (`"fail on installation on Win10. Specifically, qubesdb daemon fails to start."`).
- Accurate `For:` vs `Fixes:` links across multi-repo PR sets: [PR #10](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/pull/10) (`"Use Fixes if this is merged after ... Else please use For."`).
- Preserve existing registry values across install/upgrade (`ddadb8a`, `ab698e9`).

## 8. Avoid

- Overwriting existing `HKLM\Software\Invisible Things Lab\Qubes Tools` or `Debug Print Filter\IHVDRIVER` values without a `<RegistrySearch>` guard.
- Changing `.wxs`/`.wixproj`/`install-helper.c` from CRLF to LF, or introducing dashes into the MSI project name (`Bundle.wxs:22-23`).
- Adding new WiX NuGet packages without committing matching `.sha256` files and updating `.qubesbuilder`.
- Shipping workarounds for upstream QEMU or Windows driver bugs that can be fixed upstream (PR #12), or bumping `version`/`rel` in a PR.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools (read `main` at `90dcb223b2`, 2026-12-14).
- CI templates: https://github.com/QubesOS/qubes-continuous-integration (`devel/gitlab-host-qwt.yml` at `47b178b`).
- PR dataset:  (12 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #1, #2, #4, #5, #6, #7, #8, #10, #12.
