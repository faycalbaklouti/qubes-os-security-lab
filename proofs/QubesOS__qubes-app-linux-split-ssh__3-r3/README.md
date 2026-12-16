# split-ssh keys in a Fedora vault lose their option-file limits

Security grounds: a compromised client qube that the qrexec policy lets use a split-ssh agent can sign with keys held in the vault without the limits the user set for each key. Those limits are confirmation, one destination host and a lifetime. They are what keeps such a client from using a key whose private half never leaves the vault. Affected setups are qubes-split-ssh (an opt-in package) with `.ssh-add-option` files in a Fedora-based vault, where SELinux enforcing is the default. On Qubes OS 4.3.2 with the shipped qubes-split-ssh 1.1.0, the repository's own test `test_080` shows a key with `-c` signing without confirmation after the agent service loads it.

This page is the proof for the revision of [QubesOS/qubes-app-linux-split-ssh#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3), related to [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396).

**What breaks.** The agent service loads the keys at every start, which is at every vault boot when the agent is started at boot. Both scripts that load keys read the option file of a key only if the shell's `-r` test passes. In a Fedora vault the service's script runs as `init_t`, which may see files in `~/.ssh` but not read them, so the test fails and the key is loaded without its options. On every template, `split-ssh add` and `split-ssh reload` do the same, silently, when the option file exists but can't be read.

**The change.** Two commits on `main` `b7082e9c22cf`:

| Commit | What | Tree |
|---|---|---|
| `cc44824fef4d` | `[ -r FILE ]` becomes `[ -L FILE ] \|\| [ -e FILE ]` in `src/start-agent` and in `src/split-ssh` | `5ce03235f593` |
| `541cc52ebb4a` | three integration tests in `TC_00_Direct` | `e519a7d4912ea96868ddf7c09f0b683fe887975f` |

The existing `cat` now reads every option file that exists. If it can't, `cat` prints the file and the reason, and `set -e` stops the script before that key is loaded. The patches are in [`patch/`](patch/).

## Where it ran

A Qubes OS 4.3.2 test dom0 running in a virtual machine, with `qubes-core-dom0-4.3.53-1.fc41` and Xen 4.19.6. The templates are `fedora-44-xfce`, with SELinux enforcing, and `debian-13-xfce`. The packages were built from each commit with the spec and `debian/` files of the repository. [`build/`](build/) has the logs and hashes. "Before" is the shipped 1.1.0 from the r4.3 `current` repository. `rpm -K` says "digests signatures OK", and the Debian package matches the SHA256 in the Packages index of the repository. `current-testing` has nothing newer than 1.1.0, and `security-testing` has no split-ssh package. dom0 KSM was off. The host ran KSM, and nothing here depends on timing or memory accounting.

The tests ran with the repository's runner, with qubesd stopped:

```
QUBES_TEST_TEMPLATES=<template> python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_<template>
```

## Repository tests

| Run | Template package | dom0 test package | Result |
|---|---|---|---|
| Fedora 44, shipped | 1.1.0 | tests commit (11 tests) | `Ran 11 tests` `FAILED (failures=3)`: the 8 existing tests pass; test_080 "the agent signed without confirmation", test_090 "reload ignored: install -m 000 /dev/null", test_100 "the agent service did not fail on the option file" |
| Debian 13, shipped | 1.1.0 | tests commit, the 3 new tests | `Ran 3 tests` `FAILED (failures=1, errors=1)`: test_080 ok, test_090 "reload ignored: install -m 000 /dev/null", test_100 did not get past setUp (the client qube's qrexec agent didn't answer within 600 s) |
| Fedora 44, this branch | tests commit | tests commit | `Ran 11 tests` `OK (skipped=1)` |
| Debian 13, this branch | tests commit | tests commit | `Ran 11 tests` `OK (skipped=1)` |
| Debian 13, fix commit alone (bare metal, see below) | fix commit | fix commit (8 tests) | `Ran 8 tests in 333.993s` `OK` |

One test in each branch run was skipped by the install check in setUp ("split-ssh not installed in the template"): test_060 on Fedora and test_070 on Debian. That check runs `ls /etc/qubes-rpc/qubes.SshAgent` through `qvm-run`, which failed once in the loaded lab. Both passed in the shipped-package run on Fedora, and the change touches no code they use.

Logs: [`logs/tests-fedora-44-xfce-1-stock.log`](logs/tests-fedora-44-xfce-1-stock.log), [`logs/tests-debian-13-xfce-1-stock.log`](logs/tests-debian-13-xfce-1-stock.log), [`logs/tests-fedora-44-xfce-3-tests.log`](logs/tests-fedora-44-xfce-3-tests.log), [`logs/tests-debian-13-xfce-3-tests.log`](logs/tests-debian-13-xfce-3-tests.log), [`logs/tests-baremetal-debian-13-2-fix.log`](logs/tests-baremetal-debian-13-2-fix.log).

### The fix commit alone, on bare metal

The virtual machine that ran the test dom0 was lost while it ran the fix commit's own suite ([`logs/aborted-outage-tests-debian-13-xfce-2-fix.log`](logs/aborted-outage-tests-debian-13-xfce-2-fix.log)). So that suite ran again on a bare-metal Qubes OS 4.3.2 machine with the same `qubes-core-dom0-4.3.53-1.fc41` and Xen 4.19.6, KSM off. The template was a throwaway clone of `debian-13-xfce` with the fix-commit package installed. The test base needs a default net qube for its cleanup, and this machine has none. A throwaway net qube without an uplink was named only in `qubes-class-test.xml`, the test-only copy of `qubes.xml` that the test base prefers. The hash of the host's `qubes.xml` was the same before and after the run. A first try on another bare-metal machine had no such net qube, and its first test failed in cleanup with "'NoneType' object has no attribute 'name'". That log is kept as [`logs/aborted-netvm-tests-baremetal-fedora-44-2-fix.log`](logs/aborted-netvm-tests-baremetal-fedora-44-2-fix.log). The driver is [`scripts/run-fix-arm-baremetal.sh`](scripts/run-fix-arm-baremetal.sh), and [`logs/restore-baremetal-debian-13.log`](logs/restore-baremetal-debian-13.log) shows the machine restored.

## The user's setup, seen from a client qube (Fedora 44, this branch)

The vault holds five keys in `~/.ssh/identities.d/work/`: option files with `-c`, `-t 60` and `-h github.com`, one option file that is a link to a file with `-c`, and one key without options. The boot hook is the split_ssh Ansible role's (`systemctl --no-block restart split-ssh-agent@work.service`). After a vault boot the client signs a message with each key over `qubes.SshAgent+work` with `ssh-keygen -Y sign` ([`logs/scenario-fedora-44-xfce-tests.log`](logs/scenario-fedora-44-xfce-tests.log)):

| Key | Right after boot | 131 s after the service started |
|---|---|---|
| `-c` | refused ("agent refused operation") | refused |
| `-h github.com` | refused | refused |
| `-t 60` | signs | "not offered by the agent" |
| linked option file with `-c` | refused | refused |
| no options | signs | signs |

The error cases, same run:

```
### E1. split-ssh reload work with an option file the vault user can't read (mode 000)
$ split-ssh reload work
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied
(exit 1)
### E2. the service restarted while one option file is a dangling link
restarts: 1
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: No such file or directory
$ ssh-add -l          (client)
The agent has no identities.
### E3. the option file fixed again; the next automatic restart loads the keys
vault: qubes-split-ssh-1.1.0-1.tests.fc44.noarch, agent service active, active for 1 s, restarts 4, now 13:12:19
```

After E3 all five keys are back with their limits (the same refusals and signatures as above).

With the shipped 1.1.0, the same error steps load the key without its options and say nothing about the file ([`logs/scenario-fedora-44-xfce-stock.log`](logs/scenario-fedora-44-xfce-stock.log)). `split-ssh reload work` with a mode-000 option file prints "Identity added" for all five keys and exits 0. The service with a dangling option link reports "restarts: 0" and lists all five keys. The client view after the vault boot in that run has no result: the vault took about 100 s to start loading keys, and the scenario's 30 s client calls returned nothing. The repository's test_080 above shows the boot-time effect on 1.1.0 instead.

## SELinux policy (source-level check, not a live test)

Fedora 44 container, `selinux-policy-targeted-44.13-1.fc44` ([`checks/sepol-f44.txt`](checks/sepol-f44.txt), [`checks/labels-f44.txt`](checks/labels-f44.txt)):

```
allow init_t file_type:file { getattr relabelfrom relabelto };
allow init_t file_type:lnk_file { getattr relabelfrom relabelto };
type_transition init_t bin_t:process unconfined_service_t;
/usr/lib/split-ssh/start-agent	system_u:object_r:lib_t:s0
/usr/bin/cat	system_u:object_r:bin_t:s0
```

So `init_t` may stat the option files and links but not read them, and `cat` (`bin_t`) started by the script runs as `unconfined_service_t`, which may read them. With this branch, one or two denials per boot remain in the live vault. They all come from the script's existing `[ -f "$key" ]` test on the option-file link itself (`tclass=lnk_file`), which the loop skips anyway. That belongs to the labelling of the helper scripts, which this change leaves alone.

## Limits

- The labelling of the helpers (`/usr/lib/split-ssh/` gets `lib_t`) is not changed. `/usr/libexec/split-ssh/` would get `bin_t` from Fedora's base policy, but moving the scripts changes paths that the qubes-ansible-collections tests check.
- A private key that is itself a link is still not loaded by the Fedora service: the existing `[ -f "$key" ]` can't follow it. It fails closed and belongs to the labelling.
- A `-c` key loaded by the service is refused, never confirmed, because the service's agent has no askpass program. That was already the case on Debian.
- Not tested: the real Ansible role, whose boot hook was written from its template here. Not tested either: an SSH login to a real host with the `-h` key. The refusal is shown with `ssh-keygen -Y sign`.

## Lab notes

These are settings of the test lab, not findings. The lab's dom0 carries an openQA test stub (`/usr/local/lib/python3.13/site-packages/qubesteststub/__init__.py`) that sets `qrexec_timeout` to 120 s for every test qube. The nested Fedora test qubes needed about 118 s to start their qrexec agent, so it was raised to 600 s for these runs ([`logs/stub.diff`](logs/stub.diff)). The runs that failed before that change, and the leftovers of an interrupted run, are kept under `logs/aborted-*` and `logs/leftover*`. [`logs/PROGRESS`](logs/PROGRESS) has the timeline. The scripts that drove the runs are in [`scripts/`](scripts/).

Written with AI assistance: an AI model wrote the patch and this page and ran every build, test and scenario shown here, and a second model reviewed the plan and the patch.

<!-- models: QubesOS/qubes-app-linux-split-ssh#3 -->
## Models used for each step of QubesOS/qubes-app-linux-split-ssh#3

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution-v1.json entry 171: no lane or judge-queue record names the finder; attribution.json named in the brief is not in RESUBMIT-ATTRIB, only attribution-v1.json, which DEEP-ATTRIB.md calls its untouched input) |
| verification | unknown for the original PR (attribution-v1.json entry 171); Claude Opus 5.5 for this revision (this lane, 16 Dec: package builds, the test runs in the virtual-machine test dom0, the client scenarios, and the bare-metal run of the fix commit; transcript /srv/lanes/RESUBMIT-V3-app-linux-split-ssh/out.jsonl and this session on aws2; after a provider error at about 17:15Z the same model answered through the ai-gateway-anthropic route) |
| code | Claude Opus 5.5 (this lane, 16 Dec: both commits written in this lane; no earlier code reused; the original commit b17a6d9 was written by an unrecorded session, attribution-v1.json entry 171) |
| tests | Claude Opus 5.5 (this lane: test_080, test_090, test_100 and wait_for()) |
| review | unknown: no pre-posting review is recorded for the original PR (attribution-v1.json entry 171), GPT 6.3 Astra: plan round 1 and patch rounds 2 and 3 (16 Dec), GPT 6.3 Astra: shape round (RESUBMIT-V3-app-linux-split-ssh-PR-3-shape round 1), VERDICT ship, tree e519a7d4, GPT 6.3 Astra: prose round 1 on body and title (cuts and reader), reply round 1 (cuts and reader) |
| text | Claude Fable 5.1 (prose_writer.py, clean context: body and reply drafts); cut-only edits by GPT 6.3 Astra; the security-grounds additions, two restored facts, one word change and both disclosure sentences by Claude Opus 5.5 (this lane). The original body was written by an unrecorded session and later edited by Claude Opus 5.5 (attribution-v1.json entry 171). |
| kind judgement | Claude Opus 5.5 (lane SEC-KIND-XFAM: verdict confirmed [sec:mid], superseding SEC-KIND-SWEEP-20261214) |
<!-- /models: QubesOS/qubes-app-linux-split-ssh#3 -->
