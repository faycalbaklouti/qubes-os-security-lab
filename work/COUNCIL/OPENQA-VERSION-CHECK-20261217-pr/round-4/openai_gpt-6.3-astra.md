BLOCKING: none

NON-BLOCKING:
- Scope | The smallest fix is an opt-in openQA job that fails when mapped component versions differ across qubes. The diff does only that.
- State ownership | `main.pm:70-72` schedules the fetch and comparison. `tests/check_packages_versions.pm:22-46` owns parsing, filtering and version sets; lines 48-61 group versions by qube and report mismatches. The existing fetch at `main.pm:99` is on a mutually exclusive path.
- Reuse | Searched for `sut_packages.txt`, `github_package_mapping`, `PackageName` and version comparisons. The job reuses `tests/fetch_packages_list.pm:26-40` and the existing JSON mapping. The Python reporter at `utils/lib/openqa_api.py:441-470` warns about differences but cannot fail the openQA job.
- Deletions | None. The checks at `tests/check_packages_versions.pm:27,46` prevent a misleading pass when collection failed or no comparison was possible. No test exercises only a guard.
- Behaviour and wording | No existing operator, default or test changes. Both requested cuts are present. The commit message no longer claims exclusive scheduling; `main.pm:264` still schedules shutdown. `README:82` and the commit message now describe the explicit failure and empty-list markers produced by `lib/installedtest.pm:307-310,330-333`.
- Exact tree | Verified `9cdb0035012e1b9f26af5af7583493e7f7fed0df` against the supplied diff and commit message. Only README changed since the previous reviewed tree. The supplied shape check and the independently run commit-message check both report zero failures and warnings.

CHOICE: n/a

VERDICT: ship
