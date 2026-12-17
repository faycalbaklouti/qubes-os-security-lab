# Plan: openQA job that fails when dom0 and the templates got different versions of a Qubes component

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-maintainer-review qubes-submission-council 2026-12-17T14:40Z
guide read: openqa-tests-qubesos 2026-12-17T14:41Z (main b80457c)

## Problem
An update run can install one version of a Qubes component in dom0 and some templates and an older one in other templates. In the affected runs, Debian and Whonix templates had an older core-admin-client than dom0 and Fedora. Today the GitHub reporting script prints a warning when versions differ (`get_update_issues` in utils/lib/openqa_api.py); the update job still passes.
marmarek, status room, 17 Dec 14:27 UTC: "Can you create a test job that checks all relevant packages got the same version? Right now it's checked only by the github reporting script, and logged only as a warning (that nobody reads)." and "Probably just parsing sut_packages.txt should be enough".

## Data (public openQA API: 35 jobs that still have sut_packages.txt, the 29 weekly 64bit system_tests_update runs of 20 Aug - 17 Dec 2026 plus hw1, hw7, hw13 of 10 and 17 Dec)
- `upload_packages_versions` (lib/installedtest.pm) writes sut_packages.txt: `Dom0: <rpm -qa line>` and `<template>: <rpm -qa / dpkg -l / pacman -Q line>`; `fetch_packages_list.pm` copies the parent's file into every chained child.
- Reporting-script logic ported as is: flags linux-kernel and vmm-xen on 35 of 35 jobs (Fedora's kernel 7.3.x and xen-libs 4.21.x in fedora-44-xfce vs dom0 6.18.x and 4.19.6; on hw13 also kernel vs kernel-latest in dom0).
- Option 2 below: 24 jobs pass (all 64bit runs 20 Aug - 12 Nov), 11 fail (64bit runs since 19 Nov and the 6 hardware runs), always core-admin-client: 4.3.36 in dom0 and fedora-44-xfce, 4.3.35 in debian-13-xfce, whonix-gateway-18, whonix-workstation-18. Job 204519 (12 Nov) is the last clean run; 208440 (10 Dec) has the same skew.

## Where it runs
A. New module in its own job chained after system_tests_update. main.pm gets one `elsif (get_var('CHECK_PACKAGES_VERSIONS'))` branch next to `TEST_AEM` that loads `fetch_packages_list.pm` and the new module, so the job doesn't boot the system (works with `BACKEND=null`).
B. Module inside system_tests_update after update2.pm. No new job, but a failure fails the update job, and openQA then cancels all 26 chained children ("When a chained or parallel parent fails or is cancelled, all children will be cancelled", openQA docs/WritingTests.md).
C. Make the warning in github_reporting.py a reported failure. Stays outside openQA, only visible in GitHub comments.
Preferred: A. It is what was asked ("a test job", "parsing sut_packages.txt"), it reuses the existing fetch of the parent's list, and a failure doesn't hide the other test results.

## What it compares
1. Port the reporting script's comparison exactly (per component, every line): fails every run, see Data.
2. Per component, using the existing `utils/github_package_mapping.json` (package name -> component, first entry for lists, as `PackageName` in utils/lib/openqa_api.py does). For each component, collect each qube's set of versions and fail when two qubes differ. Skip kernel and xen-libs outside dom0 (Fedora templates carry Fedora's own). Version parsing as in `PackageName`: rpm `name-version-release.arch`, dpkg `ii` lines with the revision or `+debNNuN` cut off. A small Perl reader in the module instead of the Python class: the module runs inside os-autoinst on the worker, and openqa_api.py imports sqlalchemy and requests at load time.
3. Per package name, same skip: same result on the data, but misses components whose dom0 and VM packages have different names (mgmt-salt, split-ssh).
Preferred: 2. It reuses the reporting script's list and its idea of a component, needs no new package list besides the two names Fedora templates get from Fedora, and comparing per-qube sets keeps kernel and kernel-latest in dom0 from being compared with each other.

## Output
`record_info('versions', ..., result => 'fail')` with one block per component: the component, its package names, and each version with the qubes that have it; then `die`, as tests/whonixcheck.pm does. Missing sut_packages.txt fails the module (Mojo::File slurp croaks); a `<qube>: failed` line (written by `upload_packages_versions` when it couldn't list a qube) and a list where no component is found in two qubes fail it too, so an incomplete list never passes.

## Files
- tests/check_packages_versions.pm (new, about 40 lines, `use base "basetest"`, no SUT access)
- main.pm (+3 lines), README (+1 line under "Variables used in tests")
One commit; the repository has no unit tests (marmarek on PR #36), so the proof is openQA runs, not committed tests.

## Left out
github_reporting.py and utils/lib/openqa_api.py (the warning stays as is), templates.json (backup of the web UI; the maintainer adds the test suite), pacman output (the check does not parse it), versions that only differ in the release.

## Verification
- Scratch replay of the module over the 35 jobs, plus labelled synthetic inputs: a `Dom0: failed` list, an empty list, a dom0-only list, and job 204519's list with only qubes-split-ssh-dom0 bumped (must flag app-linux-split-ssh).
- Schedule harness: main.pm on base and branch for every test suite in templates.json with the variable unset; the module lists must be identical. With the variable set: fetch_packages_list, check_packages_versions, shutdown.
- Private openQA instance (single-instance container, BACKEND=null), parent job replaying a real sut_packages.txt, the new job chained after it. Three arms on job 209510's list: base b80457c (no check is scheduled), branch (fails in check_packages_versions naming core-admin-client, python3-qubesadmin, qubes-core-admin-client), branch with the commit reverted (no check again). Clean control on the branch: job 204519's list passes.
- Before on the real system: system_tests_update 209510 passed on openqa.qubes-os.org although the skew was there.

## Maintainer preference, evidence
- The request itself (above). Repository guide: scheduling in main.pm under `get_var`, every new variable in README, `record_info(..., result => 'fail')` then `die` (whonixcheck), "Put it where it belongs" (PR #22), don't hand-edit templates.json.
- `fetch_packages_list.pm` and the per-qube sut_packages.txt format are marmarek's (Nov 2024, commits fe89cdf, 871d08c); the job builds on them instead of new package queries.

## Decision (after round 1, GPT 6.3 Astra)
A with option 2, plus the two guards for incomplete lists (B2). Verification as above with one input across the three arms (B3). Numbers deduplicated (B1).
