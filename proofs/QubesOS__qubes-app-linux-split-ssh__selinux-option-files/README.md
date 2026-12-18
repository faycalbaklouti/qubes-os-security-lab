# split-ssh: Fedora vaults load keys without their `.ssh-add-option` restrictions

In a Fedora-based vault, the split-ssh agent service loads every key without the limits that the user set in its option file. A key meant to ask for confirmation, expire after 30 seconds or sign only for one host did none of that with the shipped 1.1.0 package. With the first version of the fix, the service applied all three limits. The runs were on Qubes OS 4.3.2 on physical hardware on 12 December 2026. The main logs are [`logs/runA-shipped.log`](logs/runA-shipped.log) and [`logs/runC-fixed-boot-lifetime.log`](logs/runC-fixed-boot-lifetime.log).

Security grounds: a compromised client qube can get signatures from keys held in the vault qube without the limits the user set for them. Policy lets the client use the agent, and the per-key limits are what still restrict it. The bug needs the opt-in qubes-split-ssh package, a Fedora-based vault with SELinux enforcing, and keys with option files. The agent service drops the limits each time it loads the keys. The Results section below shows it on Qubes OS 4.3.2 with the shipped 1.1.0.

The issue is [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396). This page tested the first version of the fix in [QubesOS/qubes-app-linux-split-ssh#3](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3), commit `a6f5411`. The revised pull request also treats an existing but unreadable option file as an error. The [record of the revised pull request](../QubesOS__qubes-app-linux-split-ssh__3-r3/README.md) tests that version.

## What breaks

In a Fedora-based vault with SELinux enforcing, the agent service `split-ssh-agent@<agent>.service` runs the script `/usr/lib/split-ssh/start-agent`. The script runs as `init_t` and tests each option file with `[ -r "${key}.ssh-add-option" ]`. SELinux denies that test on `ssh_home_t` files. So every key is loaded without the confirmation, lifetime or host limit in its option file. The tested fix drops the `-r` test and lets `cat` read the file. That works because `cat` runs as `unconfined_service_t`.

The component is `QubesOS/qubes-app-linux-split-ssh` at upstream main `b7082e9c22cffe763833c6125bdcd1c89332e749`. That is version 1.1.0 of 2026-10-22, and it was still the head on 2026-12-12. The fix tested here is [`patch/0001-start-agent-read-.ssh-add-option-without-a-r-test.patch`](patch/0001-start-agent-read-.ssh-add-option-without-a-r-test.patch). It is one commit on `b7082e9` by `faycalbaklouti`, unsigned in this record.

## Results

A client qube used each key through `qubes.SshAgent+work`, after the vault booted and the service loaded the keys. The vault used the boot hook that the `split_ssh` Ansible role writes. The shipped column is section A3 of `runA-shipped.log`, and the fixed column is `runC-fixed-boot-lifetime.log`.

| Option file | Shipped 1.1.0 | Fixed RPM |
|---|---|---|
| `-c` | signed, no confirmation | refused |
| `-t 30` | signed 47 s after the service started | signed at 17 s, gone at 74 s |
| `-h github.com` | signed arbitrary data | refused |
| none | signed | signed |
| `start-agent` AVC denials this boot | 3 | 0 |

### The issue's reproducer

The six-line reproducer ran unchanged in a fresh vault. [`scripts/runner.sh`](scripts/runner.sh) prints each line and runs it in one shell. The shipped run is A1 and the fixed run B1.

| Check and build | Result |
|---|---|
| key list after 40 s, shipped 1.1.0 | key still listed |
| key list after 40 s, fixed RPM | `The agent has no identities.` |
| AVC denials for `start-agent`, shipped 1.1.0 | 1 denial on `id_life.ssh-add-option` |
| AVC denials for `start-agent`, fixed RPM | `<no matches>` |

The key list is `split-ssh list work`. The AVC check is `ausearch -m avc -ts boot -c start-agent`.

### Regression checks

With the fixed RPM (`logs/runB-fixed.log`, sections B4, R1 and R2):

- `split-ssh reload work` still applies the options.
- A key without an option file loads at boot, and after a vault restart (`qvm-shutdown` + `qvm-start`) it signs for the client.
- `split-ssh list work` works.
- The checks of the repository's `tests/splitssh/tests.py` (test_000, 010, 030, 040, 050, 060, 070), done by hand, all PASS. The client lists the same fingerprint as the vault (test_020).
- That boot had 0 AVC denials.

An earlier verification run gives the control ([`logs/j4-earlier/run1-shipped-1.1.0.log`](logs/j4-earlier/run1-shipped-1.1.0.log), section D). With `setenforce 0`, the shipped 1.1.0 applies the options.

## Repository tests

`tests/splitssh` are `qubes.tests.extra` integration tests. They create qubes from dom0 and need the `qubes.tests` runner with qubesd stopped. They can't run in a container, and qubesd was left running on the shared host. Their checks were run by hand against the patched vault and client instead, with [`scripts/tmirror-v.sh`](scripts/tmirror-v.sh) and [`scripts/tmirror-c.sh`](scripts/tmirror-c.sh). The output is in `logs/runB-fixed.log`, section R2.

`shellcheck` 0.11.0 (Fedora 44) is clean on `src/start-agent` before and after the change. Its output was in `build/build.out`, and the `build/` folder is not part of this published record.

## Environment

- Qubes OS 4.3.2 (R4.3) on physical hardware, with Xen 4.19.6 and dom0 kernel 6.18.64-1.qubes.fc41.
- The dom0 packages are `xen-hypervisor-4.19.6-7.fc41` and `qubes-core-dom0-4.3.53-1.fc41`.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). This functional test measures no timing or memory.
- The template is a throwaway clone of `fedora-44-xfce` with no network, and `getenforce` = Enforcing.
- Its SELinux packages are `selinux-policy-targeted-44.13-1.fc44` and `qubes-core-agent-selinux-4.3.48-1.fc44`.
- It has `openssh-clients-10.2p1-16.fc44` and `socat-1.8.1.3-1.fc44`.
- Its audit package is `audit-4.2.1-1.fc44`.
- The throwaway vaults and the client run on that template with `netvm` none and 600 MB. The dom0 policy `qubes.SshAgent +work <client> <vault> allow` was removed afterwards.
- The qube clocks and the logs are in UTC, on 12 Dec 2026.

The two packages:

- Before: `qubes-split-ssh-1.1.0-1.fc44.noarch.rpm` from the r4.3 `current` repository. `rpm -K` reports digests signatures OK. Its sha256 is `e6346b479a0312eebc367ed3002bfd2a796bf15620b124fe4d774e4036667685`.
- After: `qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch.rpm`, built from main `b7082e9` plus the patch. The patch is commit `a6f5411`, and the build ran in a `fedora:44` container. It used the repository's `rpm_spec/split-ssh.spec.in` and `build/build.sh`. Its sha256 is `cb58dd95ba7457d9705605e71a0f925acf4d2f6f51084bc8291f17e02d5b8085`.

## Not covered

- A Debian-based vault on Qubes. Only `start-agent` in a Debian 13 container, which has no SELinux, was run, with main and with the fix. The options were applied in both ([`logs/j4-earlier/debian13-container-harness.log`](logs/j4-earlier/debian13-container-harness.log), script [`scripts/j4-deb-harness.sh`](scripts/j4-deb-harness.sh)).
- The real `split_ssh` Ansible role. Its boot snippet was written by hand from `roles/split_ssh/templates/rc-local-agents.j2`.
- An SSH login to a real host with the `-h` key. The refusal is shown with `ssh-keygen -Y sign`.
- Fresh package updates. The template had no network, so the packages are as shipped in the installed `fedora-44-xfce`.

## Notes on the logs

- [`logs/runB-fixed.aborted-qubesd-restart.log`](logs/runB-fixed.aborted-qubesd-restart.log) is the first attempt at run B. Another job restarted qubesd at 10:54-10:55 and cut it off, so it has no result. Run B was repeated with a wait for qubesd before each step.
- In `logs/runB-fixed.log` the B2 heading says "10 s later". The wait for qubesd, which another job restarted again at 11:00, made it 42 s, and the `-t 30` key had already expired. `logs/runC-fixed-boot-lifetime.log` repeats the boot check without that wait and shows the key present at 17 s and gone at 74 s.
- [`traces.md`](traces.md) is the trace set for the PR description. There the qube names are shortened to `vault` and `client`, and the raw logs keep the real names of the throwaway qubes.

## Files

- [`logs/setup.log`](logs/setup.log): the setup of the template and the qubes.
- [`logs/runA-shipped.log`](logs/runA-shipped.log): the runs with the shipped package.
- [`logs/runB-fixed.log`](logs/runB-fixed.log): the reproducer and the regression checks with the fixed package.
- [`logs/runC-fixed-boot-lifetime.log`](logs/runC-fixed-boot-lifetime.log): the boot check with the fixed package.
- [`logs/cleanup-k4.log`](logs/cleanup-k4.log): the clean-up.
- [`logs/j4-earlier/`](logs/j4-earlier/): the logs of the earlier verification run, with the same package versions.
- [`scripts/`](scripts/): every script that produced the logs. The reproducer is [`scripts/repro.txt`](scripts/repro.txt).
- [`patch/`](patch/): the commit as `git format-patch` wrote it.
- [`tested-paragraph.md`](tested-paragraph.md) and [`traces.md`](traces.md): the test summary and the traces written for the PR description.

<!-- models: QubesOS/qubes-issues#11396 -->
## Models used for each step of QubesOS/qubes-issues#11396

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Opus 5.5 (lane K4, 12 Dec) |
| review | earlier reviews unknown (attribution.json); this rework: GPT 6.3 Astra (council plan critic for [bug:mid] round 1 and for [sec:mid] sec-plan round 1; cuts and readers rounds 2-4) |
| text | Claude Opus 5.5 (original body, 12 Dec; prose_writer.py body and the [sec:mid] grounds, proof README security-grounds line, restorations), cuts by GPT 6.3 Astra |
| kind judgement | [sec:mid]: SEC-KIND sweep (GPT 6.3 Astra, Gemini 4 Neon), SEC-KIND-XFAM (Claude Opus 5.5), post-judge; decided by the orchestrator 2026-12-16T06:41Z (ORCHESTRATOR-DECISIONS.md) |
<!-- /models: QubesOS/qubes-issues#11396 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
