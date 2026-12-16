# qubes-task: the dom0 repository accepts more than unman's tasks, and `qubes-task list` crashes on a failed check

The [setup page](https://qubes.3isec.org/tasks.html) of unman's qubes-task has the user add a repository to dom0 that isn't limited to his task packages. The repository file has no `includepkgs` line, so dom0 takes any package from it that unman's key signs, not only the `3isec-*` tasks. The repository metadata has no signature either: `repomd.xml.asc` answers 404. dom0 runs the install scriptlets of every package from the repository as root, and four of the five task packages that were inspected run Salt there. So unman's key controls dom0 by design, and a filter wouldn't change who is trusted.

`qubes-task list` crashes with a `NameError` when its call to qubes-dom0-update fails. None of this is a security issue. The [audit notes](../../docs/audits/exp-u52-2026-12-14.md) give the verdict.

## Setup

| Item | Value |
|---|---|
| qubes-task | [unman/qubes-task](https://github.com/unman/qubes-task) at `39e88bd8748708b88b3189c0fd3dcb3fb9fe4318`, and the package `3isec-qubes-task-manager-2.0-1` from [qubes.3isec.org](https://qubes.3isec.org/rpm/r4.3/current/dom0/fc41/) |
| Qubes OS | 4.3.2 in a nested test machine under KVM, `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1, on 14 December 2026 |
| KSM | on at the host that runs the test machine; no result here depends on memory or timing |

## Results

| Check | Result | File |
|---|---|---|
| unman's key | `4B1F400DF25651B53C4141B38B3F30F9C8C0C2EF`, signing subkey valid until 2027-06-30 | log 1 |
| Signature of `3isec-qubes-task-manager-2.0-1` | `Header V4 RSA/SHA256 Signature, key ID 4731b36c: OK` | log 1 |
| The repository file from the setup page | `enabled = 1` and `gpgcheck = 1`, with no `includepkgs` and no `repo_gpgcheck` | log 1 |
| `qubes-task list` | 15 available tasks from `3isec-dom0-current`, exit 0 | log 1 |
| `qubes-task list` with a broken repository | `Failed to list tasks: name 'result' is not defined`, exit 1 | log 1 |
| Install scriptlets of six packages | four of them run `qubesctl state.apply` in `%post`, and the one for `cacher` also applies a state to every template | list 2 |
| Repository metadata, 16 December 2026 | `repomd.xml` 200 and `repomd.xml.asc` 404, both for dom0 and for templates | check 3 |
| Package list, 16 December 2026 | older builds stay next to the newer ones, for example `3isec-qubes-admin` 1-3 and 1-4 | check 3 |

The four packages with Salt in `%post` are the ones for admin, cacher, git and mullvad-vpn. For the common package and the task manager, the list shows `/bin/sh` without a script.

## Why the missing signature matters little here

Qubes OS's own dom0 repository files don't set `repo_gpgcheck` either. They fetch the metadata through metalinks (file 4). dom0 checks the signature of every package. Unsigned metadata lets whoever controls the download hold back updates or offer an older build, and older builds stay in this repository. dom0 would still check the signature of such a build. The older builds were not checked for signatures, and no downgrade was tried.

## Read from the code, not run

- The install step [passes the package name it gets](https://github.com/unman/qubes-task/blob/39e88bd8748708b88b3189c0fd3dcb3fb9fe4318/qubes-task#L40) to qubes-dom0-update with `--assumeyes --allowerasing`. It doesn't check that the name starts with `3isec-`.
- The crash comes from [line 21](https://github.com/unman/qubes-task/blob/39e88bd8748708b88b3189c0fd3dcb3fb9fe4318/qubes-task#L21), which prints `result.stderr` where the command's result is named `available_result`.
- In `qubes-task-gui`, the method that installs a package [passes the undefined name `packages`](https://github.com/unman/qubes-task/blob/39e88bd8748708b88b3189c0fd3dcb3fb9fe4318/qubes-task-gui#L38) to its signal after a successful install. Log 1 prints that method, but the GUI wasn't started.

## Related reports

The repository still offers `3isec-qubes-git` 1.04-1 and `3isec-qubes-mullvad-vpn` 2025.9-2. They contain `qubes.Git` and `update_dns.nft`, the files that [unman/shaker#36](https://github.com/unman/shaker/pull/36) and [Advisory 56](../../advisories/02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md) are about. Only the file lists were saved, so the audit neither compared the contents nor filed a new report.

## Files

| File | Content |
|---|---|
| [logs/1-install-list-and-crash.log](logs/1-install-list-and-crash.log) | key, signature, repository file, install, `list`, the crash and the cleanup |
| [logs/2-task-rpm-scriptlets.txt](logs/2-task-rpm-scriptlets.txt) | signatures, files and scriptlets of six packages from the repository |
| [logs/3-repository-check.sh](logs/3-repository-check.sh), [logs/3-repository-check.txt](logs/3-repository-check.txt) | the HTTP check of 16 December 2026 |
| [logs/4-stock-dom0-repo-files.txt](logs/4-stock-dom0-repo-files.txt) | the signature settings in the stock repository files of a bare-metal Qubes OS 4.3.2 dom0, read on 14 December 2026 |

## Names and edits

The host names are replaced with `<test-host>` and `<bare-metal-host>`, and the work paths with `<workdir>`. File 4 is the part of a longer read-only check that lists the repository files. Nothing else was changed.

File 2 is the capture as it was made, and its file lists of the cacher package and the task manager end in the middle of a path. Lines that start with `===` or `---` are labels that the test script printed before each step.

Models used: test runs and package inspection by Gemini 4 Neon, verification by Gemini 4 Neon, review and repository files by Claude Opus 5.5, HTTP check of 16 December and page by Claude Opus 5.5.

Written with AI assistance.
