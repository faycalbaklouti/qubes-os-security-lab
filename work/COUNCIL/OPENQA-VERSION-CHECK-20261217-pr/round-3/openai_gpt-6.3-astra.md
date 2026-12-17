BLOCKING:
- `commit-message-final.txt:9-10` | `main.pm:264` always schedules shutdown. The supplied schedule confirms fetch, comparison and shutdown. Other test flags still apply after `main.pm:107`. | Delete “only”.
- `README:82`, `commit-message-final.txt:12` | “If the list of a qube is missing” promises more than `tests/check_packages_versions.pm:27,46` detects. An entirely absent qube leaves no marker, and two remaining qubes with matching versions suffice for success. | Shrink the claim to “if the parent reports a failed or empty package list”.

NON-BLOCKING:
- The smallest fix is an opt-in job that fails when the parent’s package list shows different versions of a mapped component across qubes. | The executable diff stays within that scope.
- `main.pm:70-72` owns scheduling. The existing fetch at `main.pm:99` is mutually exclusive. `tests/check_packages_versions.pm:22` owns comparison: lines 23-37 read and normalize packages, 38-44 filter and group them, 46 checks comparability, and 49-60 compare and report version sets. | Keep these paths. Neither fetch runs twice in the same job.
- Searched for `sut_packages`, `upload_packages_versions`, `fetch_packages_list`, `github_package_mapping`, `PackageName` and `check_packages_versions`. | Keep the existing fetch helper and JSON mapping. `utils/lib/openqa_api.py:34-76,441-470` parses separate logs and warns without retaining qube identity. It cannot directly supply this comparison.
- No executable hunk, branch or test needs deletion. `tests/check_packages_versions.pm:27,46` prevent success without usable evidence. | The module tests observable version differences. No separate guard-only tests were added.
- The new variable selects a different startup path. No existing operator, default or test changes. The supplied schedule comparison found all 73 existing suites unchanged with the variable unset. | Keep the scheduling change and the existing shutdown path.

CHOICE: n/a
VERDICT: shrink
