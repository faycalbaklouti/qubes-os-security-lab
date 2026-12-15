# i-9 qubes-builderv2: host-side git on sources copied out of the fetch cage

Recommendation: **DO_NOT_SEND** (no issue, no PR). `[low priority]` tag: n/a.

## Facts (checked 2026-12-12)

- Upstream `QubesOS/qubes-builderv2` `main` = `12fc331b832e7384ceeba902a2af6978464857cc`
  (2026-12-01, unchanged since the audit). No upstream commit touched the git call sites since.
- Upstream already runs the fetch-stage git commands for the source hash, version tags and module
  hashes inside the executor (`plugins/fetch/__init__.py` copies the source in and runs
  `git rev-parse` / `git tag --points-at` there). Only `git-run-inplace: true` (a developer
  option) runs them on the host, against a checkout the host itself fetched.
- Upstream sets no `safe.directory`, `core.fsmonitor=false`, `GIT_CONFIG_NOSYSTEM` or similar for
  host-side git. `safe.directory` would not help anyway: it only checks ownership, and the
  copied-out tree belongs to the builder user.
- Host-side git calls that remain on fetched sources: `QubesComponent.get_version()`
  (`git describe --match='v*' --abbrev=0`, only if the source has no `version` file),
  `QubesComponent.get_source_commit_hash()` (`git rev-parse HEAD^{}`, logged in
  `check_dependencies()`), and `qb package diff` (`git status`, then `git diff | less`).

## Reproduction with real git and the real builderv2 code (harness tier)

`tests/host_git.py` builds a normal git checkout, adds one helper to its `.git/config` (plus a
`.gitattributes` line where needed), modifies one file, then calls the three upstream code paths
above directly (`qb package diff` through its click command object).

| Code path | core.fsmonitor | filter.x.clean | diff.external | diff.x.textconv |
|---|---|---|---|---|
| `get_version()` | no | no | no | no |
| `get_source_commit_hash()` | no | no | no | no |
| `qb package diff` | **runs** | **runs** | **runs** | **runs** |

Same result with git 2.43.0 (Ubuntu host, `logs/host-git-ubuntu-git2.43.log`) and git 2.54.0
(Fedora 42 container with builderv2's Python deps, `logs/host-git-fedora42.log`).

Correction to the tracker: README "PC-chain 5" and advisory 53 say `get_version()` /
`get_source_commit_hash()` execute `.git/config` helpers on the host. With the four helper types
tested they do not; only the manual `qb package diff` developer command does.

## Threat model

Attacker: whoever controls the fetch executor (disposable qube or container) that copies the
source tree, including `.git/`, back to the builder host. A git repository fetched from the
network cannot set `.git/config` keys itself (clone does not transfer config; `.gitmodules`
`update=!cmd` is not honoured), so this needs a compromised fetch cage, e.g. through a git client
bug while fetching unverified data.

Such an attacker already decides which source tree the host builds and signs: signature
verification of the fetched tag happens inside that same cage and the host trusts its output. Host
code execution through `qb package diff` additionally needs a developer to run that command by
hand. No realistic setup gains anything beyond what a compromised fetch cage already has.

## Why no patch

There is no small, idiomatic fix. git has no switch to ignore a repository's own config
(`-c core.fsmonitor=false` and `--no-ext-diff --no-textconv` still leave `filter.*.clean`, which
`git status` runs, and `.git/info/attributes` is always read). The real fix would be running
`qb package diff` in an executor like the fetch stage does, which is a feature change for a
developer command. The tracker's verified patch (`.git/config` allow-list, `--git-dir`/`--work-tree`
rewrite, many `-c` options) is far larger than maintainers accept for this impact (see
`qubes-vmm-xen#230`, `#362`). Record in the tracker as "not sent upstream: needs an already
compromised fetch cage, which already controls the built source; remaining host path is a manual
developer command; no minimal fix".

Our open builderv2 PRs #272 and #273 are unrelated (not touched).

## Files

- `tests/host_git.py`, `logs/host-git-ubuntu-git2.43.log`, `logs/host-git-fedora42.log`
- No `issue.md` / `pr.md` / `patch/` / `commit-msg.txt`: not recommended for submission.
