# Keys in a Fedora vault lose their split-ssh option limits

A compromised client qube that has access to a split-ssh agent through the qrexec policy can sign with keys held in another qube, the vault, without the limits the user set for each key. These limits are confirmation, one host, or a lifetime, and they are what stands between such a client and free use of a key whose private half stays in the vault. Only qubes-split-ssh setups with option files in a Fedora-based vault are affected, and the package is opt-in. Shown below on Qubes OS 4.3.2 with the shipped package: after a vault boot, the client signed with every key of the test vault, including the confirm-only, host-limited, lifetime-limited and linked ones. The client gets no key material and nothing the policy didn't already allow. What it loses is the limits the user set.

This is the proof for the revision of [QubesOS/qubes-app-linux-split-ssh#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3) of 15 Dec 2026, which answers [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396).

**What breaks.** In a Fedora-based vault, the agent service of qubes-split-ssh 1.1.0 loads every key without the options in its `.ssh-add-option` file. SELinux enforcing is the default on Fedora. On every template, `split-ssh add` and `split-ssh reload` also load a key without its options when the option file exists but can't be read. They say nothing about it.

**The change.** The commit is `527089fb` on `main` at `b7082e9c22cf`, tree `d63c4ac43b5819fc7edd206a95107795f7b1de2e`. Both loops that read the option file now test `[ -L FILE ] || [ -e FILE ]` instead of `[ -r FILE ]`, and the existing `cat` reads the file. They are in `src/start-agent` and in `load_from_dir()` of `src/split-ssh`. If the file exists but can't be read, `cat` prints why and `set -e` stops the script before it loads that key. Two integration tests go into `TC_00_Direct`. The commit is in `patch/`.

## Results

### Repository tests, three arms

The tests ran with the repository's own runner in the test dom0, with qubesd stopped:

```
QUBES_TEST_TEMPLATES=<template> python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_<template>
```

The dom0 test package was built from the branch, so the new tests run against each template package.

| Test | Shipped 1.1.0 | This PR | Shipped 1.1.0 again |
|---|---|---|---|
| Fedora 44: test_080, the service applies the option file | FAIL: "the agent signed without confirmation" | pass | FAIL, the same message |
| Fedora 44: test_090, an unreadable option file is an error | FAIL: "reload ignored the file: install -m 000 /dev/null" | pass | FAIL, the same message |
| Debian 13: test_080 | pass | pass | pass |
| Debian 13: test_090 | FAIL: "reload ignored the file: install -m 000 /dev/null" | pass | FAIL, the same message |
| The 8 existing tests, both templates | pass | pass | not run again |

The full suite ran from commit `fd31f51`. The final commit differs from it in one assertion of test_090, which now passes the stderr of `ssh-add` as its failure message. The difference is in `patch/tested-commit-fd31f51-to-final.diff`, and `src/` is the same in both. The two new tests ran again from the final commit. They pass on its build on both templates. On the shipped package they fail as before: both on Fedora, test_090 on Debian.

### The user's setup, seen from a client qube

The vault holds five keys in `~/.ssh/identities.d/work/`. Three have an option file with `-c`, `-t 60` or `-h github.com`. One has an option file that is a link to a file with `-c`, and one has no options. The boot hook is the one the split_ssh Ansible role writes: `systemctl --no-block restart split-ssh-agent@work.service` in `/rw/config/rc.local.d/`. After a vault boot, the client signs a message with each key through `qubes.SshAgent+work` with `ssh-keygen -Y sign`.

Fedora 44, SELinux enforcing:

| Key | Shipped 1.1.0 | This PR |
|---|---|---|
| `-c` | signed | refused |
| `-h github.com` | signed | refused |
| `-t 60`, 130 s after the service started | signed at 131 s | gone at 130 s |
| option file is a link to `-c` | signed | refused |
| no options | signed | signed |
| AVC denials for `start-agent` | 5, one per option file | 1, see below |

On Debian 13 there is no SELinux. The shipped package already applies the options after a boot, and so does this PR. The `-c`, `-h` and linked `-c` keys are refused, and the `-t 60` key is gone at 130 s with both.

One denial is left with this PR. It comes from the existing `[ -f "$key" ]` at the top of the loop, run on the option file link itself. The loop visits every entry of the directory, and following an `ssh_home_t` link needs a permission that `init_t` doesn't have. The loop skips option files right after that test anyway, so nothing changes for the keys. This belongs to the labeling half of the issue, which the PR leaves alone.

### Errors, with this PR on both templates

- The `-c` key's option file has mode 000 and the user runs `split-ssh reload work`. The command prints `cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied` and exits 1. The agent then has no keys, because reload runs `ssh-add -D` first. With the shipped package the command exits 0, and the client then signed with that key without confirmation on both templates.
- The file is made readable again and the user runs `split-ssh add work` without arguments. Every key is loaded with its options.
- The service is restarted while that option file is a dangling link. Its state is `Active: activating (auto-restart) (Result: exit-code)`, and the journal has `cat: ...: No such file or directory`. The client gets `error fetching identities: communication with agent failed`. After the file is fixed, the next automatic restart loads every key with its options. With the shipped package the service stays up and loads that key without its options. That happens on Debian too, where the client signed with the confirm-only key.

### Why `-L` and not only `-e`

A build of the same commit with plain `[ -e FILE ]` was used as an experiment and never submitted. Its patch is `patch/experiment-plain-e-never-submitted.patch`. It fails test_090 on both templates at the dangling link with "reload ignored the file: ln -sf /nonexistent". In the Fedora service it applies regular option files but not a linked one. That key signed for the client, with 2 AVC denials `{ read }` on the link (`tclass=lnk_file`). The `-L` test only needs the attributes of the link itself, which `init_t` may read.

### Must keep working

These were checked with this PR on both templates:

- A key without an option file loads at boot and signs for the client.
- `split-ssh reload` and `split-ssh add` without arguments apply the options.
- `split-ssh list` works, and the service starts from the boot hook.
- The 8 existing tests pass: key held by the agent, CLI list, forwarded list and sign, the private key staying in the vault, reload, add with arguments, bad agent names.

Lint as the repository guide lists it gives the same result on `main` and on the branch. ShellCheck reports one info note (SC2015) in the `enroll` code, which the patch doesn't touch. Black is clean. The output is in `checks/lint.txt`.

## Environment

| Item | Value |
|---|---|
| Qubes OS | 4.3.2 (R4.3) installed in a KVM virtual machine with 6 vCPU and 14 GiB; `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41 |
| KSM | off in dom0, on in the KVM host below it; this is a functional test, and nothing here depends on timing or memory accounting |
| Fedora template | `fedora-44-xfce`: `selinux-policy-targeted-44.13-1.fc44`, `qubes-core-agent-selinux-4.3.48-1.fc44`, `qubes-core-agent-4.3.48-1.fc44`, `openssh-clients-10.2p1-16.fc44`, `socat-1.8.1.3-1.fc44`, `audit-4.2.1-1.fc44`; `getenforce` gives Enforcing |
| Debian template | `debian-13-xfce`: `qubes-core-agent 4.3.48-1+deb13u1`, `openssh-client 1:10.0p1-7+deb13u4`, `socat 1.8.0.3-1+deb13u1`; no SELinux |
| Shipped packages | `qubes-split-ssh-1.1.0-1.fc44` (`rpm -K`: digests signatures OK), `qubes-split-ssh_1.1.0-1+deb13u1_all.deb`, `qubes-split-ssh-dom0-1.1.0-1.fc41`; 1.1.0 is the newest version in r4.3 `current` and `current-testing`, and `security-testing` has none (`build/shipped-repo-check-15dec.txt`) |
| Built packages | from the branch, with the repository's `rpm_spec/` and `debian/`, in Fedora 44, Fedora 41 and Debian 13 containers (`build/build.sh`); the release carries a marker (`.fix`, `.final`, `.eonly`) so each log shows which build is installed; hashes in `build/SHA256SUMS` |
| Qubes | the test runner's own qubes; for the scenario a vault and a client from the same template, no network, policy `qubes.SshAgent +work <client> <vault> allow` |

The other packages of the templates are as installed in the lab image. They weren't updated for this run.

## Not covered

- The real split_ssh Ansible role. Its boot hook was written by hand from the role's template.
- An SSH login to a real host with the `-h` key. The refusal is shown with `ssh-keygen -Y sign`.
- The labeling of `/usr/lib/split-ssh`, which the PR doesn't change. A private key that is itself a link is still not loaded by the Fedora service, because its `[ -f ]` test can't follow the link. That fails closed and is left for the labeling change.

## Notes on the logs

- The first scenario runs on the shipped package checked the `-t 60` key 70 s after the service started. They are kept in `logs/earlier-70s/`. On Debian that key still signed at 70 s, although Debian applies option files. The service adds the keys one `runuser` call at a time during boot, several seconds after it starts, as the S2 timeline in the later logs shows. A container run of `start-agent` from `main` expires a `-t 15` key on time (`checks/debian13-lifetime.txt`). So the check came too early. The scenario now checks at 130 s, and both stock scenarios ran again.
- In the first Fedora run on the shipped package, the E2 status line shows the `Drop-In:` line of systemd instead of `Active:`. The restart count beside it is right, and later logs show the `Active:` line.
- The test runner names its own qubes. The scenario's qubes are `ssh-vault` and `ssh-client` on Fedora and `ssh-vault-deb` and `ssh-client-deb` on Debian. They are the vault and the client in the text above.
- `build/verify-pkgs.sh` ran with absolute paths on the build host. They are shortened to `./` here.
- The command line that the test logs echo lacks the space after `-v`. The runner was called as `python3 -m qubes.tests.run -v <names>`, as `scripts/run-tests.sh` shows.

## Files

- `logs/`: setup, every install, test and scenario log, the state of dom0 at the start and the end, and `PROGRESS` with the time of each step.
- `scripts/`: every script that produced the logs. They ran as `proof.sh`, then `proof-extra.sh`, then `proof-final.sh`.
- `build/`: the build script and its logs, the package checks, `SHA256SUMS`, and the repository checks of 14 and 15 Dec.
- `patch/`: the commit, the plain `-e` experiment, and the difference between the tested and the final commit.
- `checks/`: the shell check, the Fedora 44 policy queries and file labels, lint, and the Debian lifetime checks.

Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
