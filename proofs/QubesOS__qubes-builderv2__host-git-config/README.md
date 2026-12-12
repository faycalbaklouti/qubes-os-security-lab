# qubes-builderv2: which host-side git commands run helpers from a fetched `.git/config`

Not sent upstream. Recorded to correct advisory 53 and the README's chain 5.

`host_git.py` builds a normal git checkout the way the fetch executor's copy-out leaves it, adds one helper to its
`.git/config` (plus a `.gitattributes` line where the helper needs one), changes one file, and then calls the real
`qubes-builderv2` code (`main` `12fc331b832e`) that runs git on the host against that directory. Each helper only
creates a marker file.

| Code path | `core.fsmonitor` | `filter.x.clean` | `diff.external` | `diff.x.textconv` |
|---|---|---|---|---|
| `QubesComponent.get_version()` | no | no | no | no |
| `QubesComponent.get_source_commit_hash()` | no | no | no | no |
| `qb package diff` (manual developer command) | runs | runs | runs | runs |

Same result with git 2.43.0 (`host-git-ubuntu-git2.43.log`) and git 2.54.0 in a Fedora 42 container with
builderv2's Python dependencies (`host-git-fedora42.log`). Evidence tier: harness with real git and real builderv2
code, not a build on a real Qubes builder.

Why it was not sent: only a compromised fetch executor can write `.git/config` (a clone does not transfer config),
and that executor already decides which source the host builds, because tag verification runs inside it. The host
path that remains needs a developer to run `qb package diff` by hand. git has no switch to ignore a repository's
own config (`filter.*.clean` still runs under `-c core.fsmonitor=false --no-ext-diff --no-textconv`), so there is
no small fix; the real fix would run `qb package diff` in an executor, which is a feature change.

Reproduce: `python3 host_git.py <qubes-builderv2 checkout> <empty workdir>` (exit 1 if any helper ran).
