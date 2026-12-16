# split-ssh: Fedora vaults load keys without their `.ssh-add-option` restrictions

Component: `QubesOS/qubes-app-linux-split-ssh`, upstream main `b7082e9c22cffe763833c6125bdcd1c89332e749` (version 1.1.0, 2026-10-22; still the head on 2026-12-12).
Fix tested: `patch/0001-start-agent-read-.ssh-add-option-without-a-r-test.patch` (one commit on `b7082e9`, author `faycalbaklouti`, unsigned in this kit).

In a Fedora-based vault (SELinux enforcing), `split-ssh-agent@<agent>.service` runs `/usr/lib/split-ssh/start-agent` as `init_t`. The script's `[ -r "${key}.ssh-add-option" ]` test is denied on `ssh_home_t` files, so every key is loaded without its `-c` / `-t` / `-h` option. The fix drops the `-r` test and lets `cat` (which runs as `unconfined_service_t`) read the file.

Security grounds: a compromised client qube can get signatures from keys held in the vault qube without the limits the user set for them. Policy lets the client use the agent, and the per-key limits are what still restrict it. The bug needs the opt-in qubes-split-ssh package, a Fedora-based vault with SELinux enforcing, and keys with option files. The agent service drops the limits each time it loads the keys. The Results table below shows it on Qubes OS 4.3.2 with the shipped 1.1.0.

## Environment

| Item | Value |
|---|---|
| Host | bare-metal Qubes OS 4.3.2 (R4.3), Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41` |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` = 0); not relevant to this functional test |
| Template | throwaway clone of `fedora-44-xfce`, no network; `selinux-policy-targeted-44.13-1.fc44`, `qubes-core-agent-selinux-4.3.48-1.fc44`, `openssh-clients-10.2p1-16.fc44`, `socat-1.8.1.3-1.fc44`, `audit-4.2.1-1.fc44`; `getenforce` = Enforcing |
| Qubes | throwaway vaults and a client on that template, `netvm` none, 600 MB; dom0 policy `qubes.SshAgent +work <client> <vault> allow` (removed afterwards) |
| Before | `qubes-split-ssh-1.1.0-1.fc44.noarch.rpm` from the r4.3 `current` repository, `rpm -K`: digests signatures OK, sha256 `e6346b479a0312eebc367ed3002bfd2a796bf15620b124fe4d774e4036667685` |
| After | `qubes-split-ssh-1.1.0-1.k4.fix.fc44.noarch.rpm`, built in a `fedora:44` container from main `b7082e9` + the patch (commit `a6f5411`) with the repository's `rpm_spec/split-ssh.spec.in` (`build/build.sh`), sha256 `cb58dd95ba7457d9705605e71a0f925acf4d2f6f51084bc8291f17e02d5b8085` |

The qube clocks and the logs are UTC, 12 Dec 2026.

## Results

Client qube, through `qubes.SshAgent+work`, after the vault booted and the service loaded the keys (boot hook as written by the `split_ssh` Ansible role):

| Option file | Shipped 1.1.0 (`logs/runA-shipped.log` A3) | Fixed RPM (`logs/runC-fixed-boot-lifetime.log`) |
|---|---|---|
| `-c` | signed, no confirmation | refused |
| `-t 30` | signed 47 s after the service started | signed at 17 s, gone at 74 s |
| `-h github.com` | signed arbitrary data | refused |
| none | signed | signed |
| `start-agent` AVC denials this boot | 3 | 0 |

The issue's six-line reproducer, run exactly as written in a fresh vault (`runner.sh` prints each line and runs it in one shell):

| | Shipped 1.1.0 (A1) | Fixed RPM (B1) |
|---|---|---|
| `split-ssh list work` after 40 s | key still listed | `The agent has no identities.` |
| `ausearch -m avc -ts boot -c start-agent` | 1 denial on `id_life.ssh-add-option` | `<no matches>` |

Regression with the fixed RPM (`logs/runB-fixed.log` B4, R1, R2): `split-ssh reload work` still applies the options; a key without an option file loads at boot and signs for the client after a vault restart (`qvm-shutdown` + `qvm-start`); `split-ssh list work` works; the checks of the repository's `tests/splitssh/tests.py` (test_000, 010, 030, 040, 050, 060, 070) done by hand all PASS, and the client lists the same fingerprint as the vault (test_020); 0 AVC denials of any kind that boot.

Control from the earlier judge pass (`logs/j4-earlier/run1-shipped-1.1.0.log`, section D): with `setenforce 0`, the shipped 1.1.0 applies the options.

## Repository tests

`tests/splitssh` are `qubes.tests.extra` integration tests: they create qubes from dom0 and need the `qubes.tests` runner with qubesd stopped. They cannot run in a container, and stopping qubesd on the shared test host was not done. Their checks were run by hand against the patched vault and client instead (`scripts/tmirror-v.sh`, `scripts/tmirror-c.sh`; output in `logs/runB-fixed.log` R2). `shellcheck` 0.11.0 (Fedora 44) is clean on `src/start-agent` before and after (`build/build.out`).

## Not covered

- A Debian-based vault on Qubes. Only `start-agent` in a Debian 13 container (no SELinux), main and fixed: options applied in both (`logs/j4-earlier/debian13-container-harness.log`, script `scripts/j4-deb-harness.sh`).
- The real `split_ssh` Ansible role (its boot snippet was written by hand from `roles/split_ssh/templates/rc-local-agents.j2`).
- An SSH login to a real host with the `-h` key (the refusal is shown with `ssh-keygen -Y sign`).
- The template had no network, so packages are as shipped in the installed `fedora-44-xfce`, not freshly updated.

## Notes on the logs

- `logs/runB-fixed.aborted-qubesd-restart.log`: the first attempt at run B, cut off when another job restarted qubesd (10:54-10:55). Kept for completeness; it has no result. Run B was repeated with a wait for qubesd before each step.
- In `logs/runB-fixed.log` the B2 heading says "10 s later", but the wait for qubesd (restarted again by another job at 11:00) made it 42 s; the `-t 30` key had already expired. `logs/runC-fixed-boot-lifetime.log` repeats the boot check without that wait and shows the key present at 17 s and gone at 74 s.
- `traces.md` is the trace set for the PR body; qube names are shortened there (`vault`, `client`). The raw logs keep the real throwaway names.

## Files

- `logs/`: `setup.log`, `runA-shipped.log`, `runB-fixed.log`, `runC-fixed-boot-lifetime.log`, `cleanup-k4.log`, the aborted run, `j4-earlier/` (judge pass logs, same package versions)
- `scripts/`: every script that produced the logs (`setup.sh`, `runA.sh`, `runB.sh`, `runC.sh`, `lib.sh`, `runner.sh`, `repro.txt`, `v-prep.sh`, `c-obs.sh`, `tmirror-*.sh`)
- `build/`: `build.sh`, `build.out`, rpmbuild logs, `SHA256SUMS`
- `patch/`: the commit as `git format-patch`
- `tested-paragraph.md`, `traces.md`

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
