# split-ssh: one Python loader reads the keys and their option files as the vault user

This page is the proof for the third revision of [QubesOS/qubes-app-linux-split-ssh#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3), related to [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396). DemiMarie asked that an option file which exists but can't be read be treated as an error, and then to switch to Python for this. The revision does both with one small Python program that the agent service and the `split-ssh` command both use.

## Why this is a security issue

The attacker is a compromised client qube that the qrexec policy lets use a split-ssh agent. It can sign with keys held in the vault without the limits the user set for each key. Those limits are confirmation at each use, one destination host and a lifetime. The private key never leaves the vault, and these limits are what restricts its use by that client. The precondition is qubes-split-ssh, an opt-in package, with option files in a Fedora-based vault, where SELinux enforcing is the default. Shown below on Qubes OS 4.3.2 with the shipped qubes-split-ssh 1.1.0 in a Fedora 44 vault, after a vault boot: a client signs with the confirmation key without any request. It also signs with the key bound to one host for an unrelated purpose, and with the 60-second key more than two minutes later.

## What breaks

Both scripts that load keys read the option file of a key only if the shell's `-r` test passes. The script of the agent service carries the SELinux label of a library file, so systemd runs it in its own domain, `init_t`, which may stat files under the user's SSH directory but not read them. The test is false and the service loads the key without its options. That happens at every start of the service, which is every vault boot when the agent is started at boot. On every template, `split-ssh add` and `split-ssh reload` skip an option file that exists but can't be read, silently.

## The change

Two commits on `main` at 1.1.0, commit b7082e9c22cf. The patches are in [`patch/`](patch/).

| Commit | What | Tree |
|---|---|---|
| `9219516` Read .ssh-add-option whenever it exists | new `src/load-keys` (Python) replaces the key-loading loops of `start-agent` and `split-ssh`; `start-agent` runs it as the vault user through `runuser`, like `ssh-agent` and `ssh-add`; the packages list the file and depend on Python | `27c0d8158a21` |
| `04f49c6` tests: cover unreadable .ssh-add-option files | three integration tests in `TC_00_Direct`; the socket poll loop becomes `wait_for()`, shared with the new waits | `953d3d79570b` |

`load-keys <keydir>` loads the private keys of one directory into the agent at `SSH_AUTH_SOCK`. It reads a key's option file whenever the path exists, and a dangling link counts as existing. If it can't read the file, or the file holds a NUL byte, the program prints the file and the reason and does not load that key. When the split-ssh command calls it, the first key that fails ends the run with a non-zero status, as the shell's exit-on-error did before. When the service calls it, with `--ignore-errors`, the program still loads the other keys and exits 0. The service keeps running with the keys that loaded, as it did when `ssh-add` failed, and the error is in its journal. The service's `ssh-add` messages ("Identity added", "The user must confirm each use of the key", "Lifetime set to") now reach the journal too.

## Where it was tested

Qubes OS 4.3.2 on bare metal, dom0 `qubes-core-dom0-4.3.53-1.fc41` with Xen 4.19.6. Every log header carries the versions and the boot id. The vault templates were throwaway clones of the Fedora 44 and Debian 13 Xfce templates, the Fedora one with SELinux enforcing. Each had one vault and one client qube and a qrexec policy allowing the client to use the vault's agent.

Three builds were installed in turn. "Shipped" is qubes-split-ssh 1.1.0 from the Qubes repositories. "Fixed" is the package built from the first commit. "Branch" is the package built from the branch head, whose dom0 part carries the three new tests. The containers used the repository's own packaging files for Fedora 44, Fedora 41 (the dom0 tests package), Debian 13 and Arch. The build logs are in [`build/`](build/) and the sums in [`build/SHA256SUMS`](build/SHA256SUMS). The Arch package was built, not installed.

The vault holds five keys under `~/.ssh/identities.d/work/`, each named after its option file:

| Key comment | Option file |
|---|---|
| `confirm-each-use` | `-c` |
| `only-github` | `-h github.com` |
| `lifetime-60s` | `-t 60` |
| `linked-options` | a link to a file holding `-c` |
| `no-options` | none |

A boot hook copied from the Ansible role (`systemctl --no-block restart split-ssh-agent@work.service` from rc.local) starts the service at boot. The client lists the forwarded agent and tries to sign a message with every key (`ssh-keygen -Y sign`). Full logs: [`logs/bare-metal/`](logs/bare-metal/).

## Results

### After a vault boot (section S2 of the scenario logs)

| Template, package | AVC denials | Client signs with | Client is refused |
|---|---|---|---|
| Fedora 44, shipped 1.1.0 | 5 (`start-agent` as `init_t` reading each option file) | all five keys | none |
| Fedora 44, fixed | 0 | `lifetime-60s`, `no-options` | `confirm-each-use`, `only-github`, `linked-options` |
| Debian 13, shipped 1.1.0 | n/a | `lifetime-60s`, `no-options` | `confirm-each-use`, `only-github`, `linked-options` |
| Debian 13, fixed | n/a | `lifetime-60s`, `no-options` | `confirm-each-use`, `only-github`, `linked-options` |

Decisive lines, Fedora 44 shipped ([`scenario-fedora44-shipped.log`](logs/bare-metal/scenario-fedora44-shipped.log)):

```
SELinux Enforcing; AVC denials this boot: 5
      1   avc:  denied  { read } for  comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Write signature to m.sig
  => SIGNED for the client
```

Section S3, 131 s after the service started: the agent still offers the `-t 60` key and it still signs.

Fedora 44 fixed ([`scenario-fedora44-fixed.log`](logs/bare-metal/scenario-fedora44-fixed.log)):

```
SELinux Enforcing; AVC denials this boot: 0
start-agent[794]: Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
start-agent[794]: The user must confirm each use of the key
start-agent[796]: Lifetime set to 00:01:00
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Couldn't sign message (signer): agent refused operation
  => refused
```

Section S3: `key 'lifetime-60s': not offered by the agent`. Section S4 gives the service's agent a lab-only askpass program that logs each prompt and answers yes. The agent then asks before using the two confirmation keys: `prompt=confirm: Allow use of key confirm-each-use?`. Without such a program the agent refuses, which is what a client sees on a stock vault.

### An option file that exists but can't be read (sections E1 to E4)

| Case | Shipped 1.1.0 (both templates) | Fixed (both templates) |
|---|---|---|
| `split-ssh reload work` with `id_confirm.ssh-add-option` at mode 000 | `(exit 0)`, all keys loaded, nothing said | `/home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied`, `(exit 1)`, `The agent has no identities.` |
| the file readable again: `split-ssh add work`, then `split-ssh add work /tmp/dummy-key` | both `(exit 0)` | both `(exit 0)`, five keys plus `dummy-test` |
| the service restarted while the option file is a dangling link | key loaded without its options; the journal names no file | journal: `.../id_confirm.ssh-add-option: No such file or directory`; `confirm-each-use` absent, the other four keys present, `restarts 0` |
| the link replaced by a readable file: `split-ssh reload work` | `(exit 0)` | `(exit 0)`, all five keys |

### SELinux domains (section P, Fedora 44, fixed)

The helper scripts stay `lib_t`. A probe program at the same path opens an option file and prints its own domain. Started by systemd as a plain service, it runs as `init_t` and gets `Permission denied`:

```
avc:  denied  { read } for  comm="rvss-probe" name="id_life.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
```

Started through runuser as the vault user, the way the start script now runs the loader, it runs as `unconfined_service_t` and reads the file (`read ok: [b'-t', b'60']`). The agent of the service runs in that domain on both packages.

### The repository's integration tests

`tests/splitssh/tests.py`, run with `qubes.tests.run` in dom0. Each run installs the dom0 tests package built from the named commit, stops qubesd, runs the tests against a test-only copy of qubes.xml, then removes the package and restarts qubesd ([`run-tests.sh`](harness/bare-metal/run-tests.sh)).

| Package in the template | dom0 tests package | Fedora 44 (enforcing) | Debian 13 |
|---|---|---|---|
| shipped 1.1.0 | branch (11 tests) | `Ran 11 tests in 324.954s`, `FAILED (failures=3)`: test_080 "the agent signed without confirmation", test_090 "reload ignored: install -m 000 /dev/null", test_100 "the agent service did not report the option file" ([log](logs/bare-metal/tests-fedora44-shipped.log)) | `Ran 11 tests in 276.888s`, `FAILED (failures=2)`: test_090, test_100; test_080 passes, Debian has no SELinux ([log](logs/bare-metal/tests-debian13-shipped.log)) |
| fixed (first commit alone) | first commit (8 tests) | `Ran 8 tests in 171.780s`, `OK` ([log](logs/bare-metal/tests-fedora44-fix-commit.log)) | not run |
| branch | branch (11 tests) | `Ran 11 tests in 232.057s`, `OK` ([log](logs/bare-metal/tests-fedora44-branch.log)) | `Ran 11 tests in 189.803s`, `OK` ([log](logs/bare-metal/tests-debian13-branch.log)) |
| shipped 1.1.0 again, the three new tests only | branch | `Ran 3 tests in 135.973s`, `FAILED (failures=3)`: test_080, test_090 "reload ignored: printf -- '-c\0\n' >", test_100 ([log](logs/bare-metal/tests-fedora44-shipped-new-tests.log)) | not run |

### `load-keys` on its own

[`harness/semantics/sem.out`](harness/semantics/sem.out) is a run as an unprivileged user against a real `ssh-agent`, 15 cases. Keys without option files load. Readable options apply (`-c`, and a `-t 2` key is gone after 3 s). A mode-000 file, a dangling link, a directory and a NUL byte as the option file each stop the default run with `(exit 1)` and an empty agent. With `--ignore-errors` each is reported and skipped and the other keys load. A link to a readable file applies its options. Non-key files, hidden files, `.pub` and option files are skipped. An empty or missing directory gives `no keys found`. A key named `-dash` loads.

## Limits

A `-c` key loaded by the service is refused, never confirmed, unless the service's agent has an askpass program. The confirmation request shown in S4 used a lab-only program that approves everything. The `-h` key's refusal is shown with `ssh-keygen -Y sign`, not with an SSH login to a real host. The boot hook was copied from the Ansible role's template, and the role itself did not run. The Arch package was only built. The labelling of the helper scripts (`lib_t`) is unchanged: DemiMarie called the issue "both an SELinux labeling bug and an error-handling bug", and the labelling half stays open on the issue.

## Reproduce

[`harness/bare-metal/`](harness/bare-metal/) holds the scripts in the order the driver runs them. `setup.sh` makes the clones, the qubes and the policy. `tpl-install.sh` installs one build into a template. `scenario.sh` runs sections S1 to P. The scripts whose names start with v run in the vault and the client observation script in the client. `run-tests.sh` runs the repository tests. `cleanup.sh` removes everything the lane made. `build/build.sh` and `build/build-arch.sh` build the packages in containers from a repository path and a ref. `harness/semantics/sem.sh` is the standalone check of `load-keys`.

Models used: reading of the thread and the repository, the duplicate check, the SELinux policy query and the design by Claude Opus 5.5 (one stretch of that turn through a second route to the same model); the plan, load-keys, the changes to both scripts and the packaging, the tests, the build and bare-metal harness, every run shown here, the answers to the critics and this page by Claude Fable 5.1 (the refusal fallback after Claude Opus 5.5 declined the later turns); review by GPT 6.3 Astra (plan round 1, patch round 2, shape round 3 on tree 4f35db1bff0e, shape round 4 on tree 953d3d79570b); the PR text and the reply by Claude Fable 5.1 from a fact sheet in a clean context; the PR text cut and read by Gemini 4 Neon in round 1 (GPT 6.3 Astra returned no answer), the reply cut and read by GPT 6.3 Astra in round 1; both reviewed again in round 2 by GPT 6.3 Astra.
Written with AI assistance.
