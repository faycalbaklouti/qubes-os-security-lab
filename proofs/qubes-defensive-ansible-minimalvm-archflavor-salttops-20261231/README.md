# Defensive patches for Ansible, minimal templates and Salt packaging

This bundle fixes real defects in the Qubes OS Ansible collection, the minimal Arch template build, the minimal VM systemd files and the Salt packaging. The 18 patches cover four repositories.

Nothing here is a security fix under the Qubes OS threat model. Every item is a functional, reliability or hardening bug.

## Patches

| Repository | Patches | What changes |
|---|---|---|
| qubes-ansible | 8 (6 fixes, 2 test commits) | Fetching a file now uses the connection user and quotes the path. A failed dom0 install or audio switch fails the task. The default strategy script keeps the first backup. Qubes without a template are created. Removetags removes every tag. |
| qubes-builder-archlinux | 2 | The minimal flavor no longer installs the recommended meta package, which pulls in passwordless root. Pacman in the group stage gets the proxy for https too. |
| qubes-core-agent-linux | 5 (4 fixes, 1 test commit) | The preset names each qubes-psu-client instance on its own line. The minimal VM script switches zram swap off first and skips a missing sysctl file. The bluetooth unit starts after qubes-sysinit. |
| qubes-mgmt-salt | 3 | The YAML dumper keeps nested FORMULA values. The reactor path in the minion defaults names the installed file. A stray rpm attribute line is gone. |
| qubes-mgmt-salt-base-config | 0 | Left unchanged, see below. |

Apply the patches in order with `git am` on the base commits that `trees.json` lists.

## Findings that did not hold, or were left out

- The service value `0` in the qube facts module is correct as written. Qubes OS treats any non-empty feature value as enabled, and `qubesadmin` documents that `'0'` is true. No change.
- The qubesctl man page is not world-writable. A lone `%attr` line has no effect, and a toy rpm built from the real file list gives mode 0644. The patch only removes a misleading line.
- `QubesVM._klass` exists in the current `qubesadmin`, so the template class comparison did not crash. The patch switches to the public property.
- A missing sysctl file only logged an error. The script has no `set -e`, so its exit status did not change.
- The `/etc/hosts` backslash bug is in `PKGBUILD.install` of qubes-core-agent-linux. That file was excluded, and the builder scripts never touch `/etc/hosts`.
- Nothing enables the base-config state tops. Enabling them is a maintainer decision, and `user-dirs.sls` still has an empty `name:` key. The dumper change only keeps the data in `MGMT_STATE_TOPS`.
- The qube facts devices key differs from its documentation. Changing it would break users, so it stays.
- The Salt `user` environment, the Debian virtual-machines postinst and the other excluded files are untouched.

## How it was checked

`verify.sh` clones each base commit, applies the patches and compares the tree hash with `trees.json`. Every check then runs on the base tree, where it must fail, and on the patched tree, where it must pass. `verification.log` is the output.

Run it with `QUBES_REPOS_DIR` pointing at a directory with clones of the five repositories and of `qubes-core-admin-client`. The script installs `ansible-core` into a temporary virtual environment when needed.

The checks use mocks and stub chroots. They did not run on a live Qubes OS system or build a full package. The dom0 update tests mock `libdnf5`, and the connection tests mock `subprocess`.

One order effect: the dom0 update fix alone breaks two older unit tests that expected `exit_json`. The test commit that follows updates them.

Written with AI assistance: Gemini 4 Carbon found the issues, Claude Sonnet 5.5 wrote patches, tests, harnesses and proof README, and Gemini 4 Neon reviewed the patches, tests and proof README, without hand checks.
