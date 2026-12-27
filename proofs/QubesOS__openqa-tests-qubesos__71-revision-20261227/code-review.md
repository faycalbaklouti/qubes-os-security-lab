# Independent Cross-Family Shape Review: QubesOS/openqa-tests-qubesos#71

- Repository: `QubesOS/openqa-tests-qubesos` (`lab host:/tmp/rev-openqa71-20261226/repo`)
- Base commit: `9678470cddcaa9ac1d8a91c07b9cf68fa9b964f3`
- Reviewed HEAD commit: `57a041efaef3c1dc963eda9b67f12723b7e80792` (unsigned, 1 commit)
- Verified tree (`git rev-parse HEAD^{tree}`): `9b7ac14484085273aa8434d32db6b6da157e26f0`
- Code author model: `openai/gpt-6.3-astra`
- Shape reviewer model: `ai-gateway/gemini/gemini-4-carbon`
- Guides read: `qubes-code-quality/references/repos/openqa-tests-qubesos.md`, `references/families/build-ci.md` (`2026-12-27T03:07:53Z`)
- Verdict: `SHIP` (0 blocking points)

## Maintainer Request Checked

`@marmarek` requested that `tests/check_packages_versions.pm` not fail on Arch-only tests or on runs that report no known package formats (such as Windows-only runs that report no versions), and instead call `record_info` and exit early (green).

## Five Shape-Review Questions (C5.5)

1. Smallest change that fixes the symptom, and whether the diff does only that:
   Against the prior PR revision (`5985101277af992f74049e1a6dbcf6483c10d794`), the smallest fix is three tight adjustments (`2 files changed, 8 insertions(+), 4 deletions(-)`): treat a missing `sut_packages.txt` as empty (`-e $list ? $list->slurp : ''`), fail only on an explicit `^(\S+): failed$` sentinel instead of empty `qube: ` lines, and replace `die "no component found in more than one qube"` with `record_info('skip', 'no component found in more than one qube'); return;`, plus the matching one-line `README` update. Across the full PR against `9678470cddcaa9ac1d8a91c07b9cf68fa9b964f3` (`3 files changed, 74 insertions(+)`), the diff adds only `tests/check_packages_versions.pm` (70 lines), its `CHECK_PACKAGES_VERSIONS` branch in `main.pm` (3 lines), and its variable entry in `README` (1 line). It does only that.

2. Owner of the state and duplication audit:
   `lib/installedtest.pm:upload_packages_versions` (`297-342`) produces `sut_packages.txt`, `tests/fetch_packages_list.pm` (`26-41`) fetches it from the parent job (returning early without writing the file on HTTP 404 or when no parent job exists), and `tests/check_packages_versions.pm` (`19-66`) owns cross-qube version comparison in `CHECK_PACKAGES_VERSIONS` child jobs.
   - Cross-qube version comparison in Perl test modules: `0` places on base `9678470cddca`, `1` place on HEAD (`tests/check_packages_versions.pm:23-65`).
   - Note on cross-language parsing relationship: `utils/lib/openqa_api.py:PackageName` (`34-76`) parses RPM and dpkg package lines in Python for external GitHub reporting tools, whereas openQA jobs execute Perl modules under os-autoinst. Keeping the 10-line regex extraction inline in `tests/check_packages_versions.pm:28-38` (explicitly referencing `PackageName` in the comment on line 32) avoids shelling out to Python inside an os-autoinst module. `style-check --kind shape` reports 0 warnings and 0 failures.

3. Existing helpers, constants, and fixtures reused (and what was searched):
   Searched the repository for `use base`, `record_info`, `sut_packages`, `Mojo::`, and `github_package_mapping`. The commit reuses:
   - `tests/fetch_packages_list.pm` in `main.pm:71` rather than re-fetching `sut_packages.txt`.
   - `utils/github_package_mapping.json` via `get_required_var('CASEDIR')`, `Mojo::File::path`, and `Mojo::JSON::decode_json` (`tests/check_packages_versions.pm:19-23`).
   - `basetest` (`tests/check_packages_versions.pm:16`), matching host-side modules such as `tests/isosize.pm:12` so `installedtest::post_fail_hook` does not attempt VM console commands in a VM-less job.
   - `record_info('skip', ...)` followed by `return;` (`tests/check_packages_versions.pm:47-50`), matching `tests/whonixcheck.pm:27-30`.
   - `record_info('versions', $mismatches, result => 'fail')` followed by `die` (`tests/check_packages_versions.pm:62-65`), matching `tests/whonixcheck.pm:59,71`.

4. Anything to delete (hunks, branches, or tests):
   Nothing to delete. Every branch in `tests/check_packages_versions.pm`, the 3-line `elsif` in `main.pm`, and the 1-line `README` bullet are necessary.

5. Changes beyond the requested scope:
   None. No Arch `pacman` parser or unrelated test behavior was added; unrecognized formats and single-qube listings skip cleanly as requested.

## Verification Checklist

- Tree hash: `git rev-parse HEAD^{tree}` verified as `9b7ac14484085273aa8434d32db6b6da157e26f0` on clean checkout `57a041efaef3c1dc963eda9b67f12723b7e80792` (parent `9678470cddcaa9ac1d8a91c07b9cf68fa9b964f3`).
- Author and commit hygiene: Author and Committer are both `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no `Co-authored-by` or tool trailers. Subject `Add a job checking component versions across qubes` is 50 characters (imperative, capitalized, no trailing period, within repo p90 of 58), body is 3 lines wrapped at <= 69 columns, and `style-check --kind commit-msg --repo QubesOS/openqa-tests-qubesos` exits 0 (`0 failures, 0 warnings`).
- README update: `README:82` documents `CHECK_PACKAGES_VERSIONS` accurately in one concise line matching surrounding entries (`Fail on mismatch or failed; skip if none to compare`).
- Perl syntax and idioms: Independently verified `perl -w -c` (with warnings enabled) on both `tests/check_packages_versions.pm` and `main.pm` (`syntax OK`, zero warnings). GPLv2+ header, 4-space indentation, `use strict;`, `1;`, and `# vim: set sw=4 et:` match repo conventions.
- Edge cases verified independently:
  - Missing `sut_packages.txt` (parent returned 404 in `fetch_packages_list.pm`): records `['skip', 'no component found in more than one qube']` and returns green.
  - Zero-byte `sut_packages.txt`: records `skip` and returns green.
  - Empty qube line (`win10: `, produced when `upload_packages_versions` sees empty output): ignored cleanly; skips if fewer than two qubes report a mapped component, and neither masks matches (`8a`) nor masks mismatches (`8b`) among remaining qubes.
  - Arch-only (`pacman -Q` lines alone, and `Dom0` RPMs + `archlinux` `pacman -Q` / `command not found` lines together, including multiple `Dom0` packages mapping to one component): `keys %{$versions{$component}}` is at most 1 (`Dom0`), so it records `skip` and returns green.
  - `Dom0`-only listing: records `skip` and returns green.
  - Fedora template `kernel` and `xen-libs`: skipped for non-`Dom0` qubes (`line 40`) so Fedora's upstream kernel/xen-libs packages do not false-fail against `Dom0`.
  - Explicit failure (`Dom0: failed` or `fedora-44: failed` from `lib/installedtest.pm:310,333`): still dies immediately with `the parent job failed to list packages of <qube>`.
  - Version mismatch across 2 or 3 qubes (RPM vs dpkg, including epoch stripping and Debian `-revision` / native `+suffix` stripping): still calls `record_info('versions', ..., result => 'fail')` and dies.
- Proof validity (`proof/`): `before.log`, `after.log`, `syntax.log`, `git-show.txt`, `revision.diff`, and `metadata.json` are consistent and reproducible with `verify_check_packages_versions.pl`.

## Blocking and Non-Blocking Points

- Blocking points: None (`0`).
- Non-blocking note: As recorded in `proof/metadata.json` (`"live_openqa": false`), verification ran against the real Perl/Mojolicious runtime and `utils/github_package_mapping.json` with lightweight `basetest`/`testapi` stubs rather than a live `openqa.qubes-os.org` worker job (which maintainers trigger via `openQArun`).
