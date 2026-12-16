BLOCKING: none

NON-BLOCKING:
- Rejecting a repository name that differs from the qrexec argument before constructing the path is the smallest fix, and the diff does only that. | Keep `git/qubes.Git:10-12`.
- The service script owns repository selection. It reads the name at `git/qubes.Git:5`, checks its format at line 8, compares it with the argument at line 12 and constructs the path at line 13. | Keep the single comparison. Neither format check duplicates it.
- A repository-wide search for `QREXEC_SERVICE_ARGUMENT`, `qubes.Git`, both Git pack commands, repository paths and test fixtures found no existing comparison helper, constant or fixture. | Keep the existing `|| exit 1` convention.
- No redundant hunk, branch or test exists. The comment explains why the two names must agree. | Delete nothing. No test exercises only a guard.
- Calls without a repository argument now fail, including under wildcard policy. The [shipped client](https://github.com/unman/shaker/blob/963a992539822518245dfb40533f909e33cac51e/git/git-qrexec#L6) already sends both names. No existing operator, policy default or test changes. | Retain the compatibility note in the PR description.

CHOICE: n/a
VERDICT: ship
