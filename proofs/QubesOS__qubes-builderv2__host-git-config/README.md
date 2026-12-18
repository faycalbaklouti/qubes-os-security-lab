# qubes-builderv2: which host-side git commands run helpers from a fetched `.git/config`

Of the host-side git calls in qubes-builderv2, only a manual developer command ran helpers from a fetched git config. That command is `qb package diff`, and the calls that every build makes ran none. The test is a harness with real git and the real qubes-builderv2 code, not a build on a real Qubes builder. The logs are [`host-git-ubuntu-git2.43.log`](host-git-ubuntu-git2.43.log) and [`host-git-fedora42.log`](host-git-fedora42.log).

This was not sent upstream. It was recorded to correct [advisory 53](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) and chain 5 in the [tracker's README](../../README.md).

## Result

- `QubesComponent.get_version()`: no helper ran.
- `QubesComponent.get_source_commit_hash()`: no helper ran.
- `qb package diff`, a manual developer command: all four helpers ran.

The four helpers were:

- `core.fsmonitor`
- `filter.x.clean`
- `diff.external`
- `diff.x.textconv`

The result held with git 2.43.0 ([`host-git-ubuntu-git2.43.log`](host-git-ubuntu-git2.43.log)). It also held with git 2.54.0 in a Fedora 42 container with builderv2's Python dependencies ([`host-git-fedora42.log`](host-git-fedora42.log)).

## How it works

[`host_git.py`](host_git.py) builds a normal git checkout, the way the copy-out of the fetch executor leaves it. It adds one helper to the checkout's `.git/config`, plus a `.gitattributes` line where the helper needs one, and it changes one file. Then it calls the real qubes-builderv2 code that runs git on the host against that directory. That code is `main` at `12fc331b832e`. Each helper only creates a marker file.

To reproduce, run `python3 host_git.py <qubes-builderv2 checkout> <empty workdir>`. It exits 1 if any helper ran.

The logs don't record the KSM state of the machines. The harness measures no timing or memory.

## Why it was not sent

Only a compromised fetch executor can write `.git/config`, because a clone does not transfer config. That executor already decides which source the host builds, because tag verification runs inside it. The host path that remains needs a developer to run `qb package diff` by hand.

git has no switch to ignore a repository's own config. `filter.*.clean` still runs under `-c core.fsmonitor=false --no-ext-diff --no-textconv`, so there is no small fix. The real fix would run `qb package diff` in an executor, which is a feature change.

Models used: tests by a model that the test record doesn't name, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
