# qubes-core-qrexec: the RemoteVM transport is given the caller's target, not the one the policy resolved

End-to-end record for the fix "policy: pass the resolved target to the RemoteVM transport", which fixes QubesOS/qubes-issues#10914. Run on 13 December 2026.

## What breaks

When a qrexec call ends up at a RemoteVM, dom0 tells the relay qube to run `TRANSPORT_RPC+<target>+<service>`. `<target>` is the qube the caller asked for. It should be the qube the policy resolved.

After an `ask` prompt or an `allow target=` redirect the two differ. Then one of two things happens:

- The caller named no target (`qvm-copy file`, or a rule for `@default`). The relay gets `@default` and the call fails. This is issue #10914.
- The caller named another RemoteVM behind the same relay. The call goes there, whatever the user picked in the dom0 prompt and whatever `target=` says. The other system still applies its own policy to the call.

## What was tested

| | |
|---|---|
| Fix on upstream `main` | commit `96ed05148b42072ef10149eb2f5e29e8a523aab0`, tree `750bede58f66cdd538d2f75e1253fad1f9c75e03`, parent `af105736920a03d5ad1baa4c0406c67578404d20` ([`patches/remotevm-transport-target-main.patch`](patches/remotevm-transport-target-main.patch)) |
| Unit tests and lint | on that commit and on its parent |
| Live runs | the same change on top of `v4.3.15` ([`patches/remotevm-transport-target-r43.patch`](patches/remotevm-transport-target-r43.patch)), built as RPMs. The test systems run Qubes OS 4.3.2; `main` is 4.4, and no 4.4 system was available |

On `release4.3` the changed line is wrapped differently than on `main`, so the `main` commit does not cherry-pick cleanly. The 4.3 patch is the same change on the 4.3 layout.

## Result: three arms

`a20-work` runs `qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt`. The stock rule `qubes.Filecopy * @anyvm @anyvm ask` opens the dom0 prompt, where `a20-drop-remote` is typed and confirmed with Enter. In all three arms the policy daemon logs `qubes.Filecopy+: a20-work -> a20-vault-remote: allowed to a20-drop-remote`.

| Arm | dom0 packages | The relay qube is called with | The file lands in | Regression test |
|---|---|---|---|---|
| 1 | official `qubes-core-qrexec-4.3.15-1.fc41` | `test.Relay+a20-vault-remote+qubes.Filecopy+` | `a20-vault` | FAIL |
| 2 | 4.3.15 built with the fix | `test.Relay+a20-drop-remote+qubes.Filecopy+` | `a20-drop` | PASS |
| 3 | official packages installed again | `test.Relay+a20-vault-remote+qubes.Filecopy+` | `a20-vault` | FAIL |

Logs of the prompt runs: [`logs/arm1-stock/arm1-stock-G1-filecopy-named-remotevm.txt`](logs/arm1-stock/arm1-stock-G1-filecopy-named-remotevm.txt), [`logs/arm2-fixed/arm2-fixed-G1-filecopy-named-remotevm.txt`](logs/arm2-fixed/arm2-fixed-G1-filecopy-named-remotevm.txt), [`logs/arm3-reverted/arm3-reverted-G1-filecopy-named-remotevm.txt`](logs/arm3-reverted/arm3-reverted-G1-filecopy-named-remotevm.txt).

The regression test is [`rerun-kit/repro-run.sh`](rerun-kit/repro-run.sh). It needs no prompt: it makes a direct call, a call through `allow target=` and a call to `@default` through `allow target=`, and checks where each one ran. Its three arms ran as one sequence, and once more from scratch on a second system: [`logs/three-arm-sequence/`](logs/three-arm-sequence/), [`logs/rerun-kit-on-second-system/`](logs/rerun-kit-on-second-system/).

The prompt in arm 1, with the target typed (full dom0 screen; it looks the same in arms 2 and 3):

![dom0 prompt in arm 1: source a20-work, operation qubes.Filecopy, target a20-drop-remote](screenshots/arm1-stock-G1-filecopy-named-remotevm.png)

A package rebuilt from `v4.3.15` without the fix, with the same recipe as the fixed one, behaves like the official package ([`logs/arm1b-stock-rebuild/`](logs/arm1b-stock-rebuild/)). So the difference in arm 2 comes from the fix and not from the rebuild.

## Other cases, before and after

| Case | Official 4.3.15 | With the fix |
|---|---|---|
| `qvm-copy file`, `a20-drop-remote` picked in the prompt (issue #10914) | relay called with `@default`, "Request refused" | file lands in `a20-drop` |
| `allow target=a20-drop-remote`, caller names `a20-vault-remote` | runs in `a20-vault` | runs in `a20-drop` |
| `@default allow target=a20-drop-remote` | "Request refused" | runs in `a20-drop` |
| RemoteVM named by UUID | relay called with `uuid:...`, "Request refused" | runs in `a20-vault` |
| Two systems: file copy to `air-vault`, `air-drop` picked in the prompt | file lands in `air-vault` on the second system | file lands in `air-drop` |
| Two systems: `allow target=air-drop`, caller names `air-vault` | runs in `air-vault` | runs in `air-drop` |
| Two systems: the same, for a service the second system denies for `air-vault` | "Request refused", denied by the second system's policy | runs in `air-drop` |

Logs: `remotevm-cases.txt`, `two-systems-cases.txt` and the `G2`/`G3` prompt logs in [`logs/arm1-stock/`](logs/arm1-stock/), [`logs/arm2-fixed/`](logs/arm2-fixed/) and [`logs/arm3-reverted/`](logs/arm3-reverted/); the UUID case is in [`logs/three-arm-sequence/`](logs/three-arm-sequence/).

## Limits seen on the unfixed package

Run on the official package: [`logs/limits-official/limits.txt`](logs/limits-official/limits.txt).

- An explicit `deny` rule for the RemoteVM the caller names still denies the call (case L1). Until the fix is installed, this is the way to keep a qube away from a RemoteVM.
- With the documented `qubesair.SSHProxy` script, a call that names a RemoteVM behind another relay qube, or a local qube, fails in the relay, which has no QubesDB entry for that name (cases L2 and L3).
- The other system's policy applies as usual. A service it denies for the named qube is refused there (two-systems case AIR3).

## Must keep working

Written before the run with the fix. Each item was run on the official package and on the fixed one, with the same result: [`logs/arm1-stock/must-keep-working.txt`](logs/arm1-stock/must-keep-working.txt), [`logs/arm2-fixed/must-keep-working.txt`](logs/arm2-fixed/must-keep-working.txt). The two logs differ only in the date `qubes.GetDate` printed, the names of the disposables, and a line number in the test policy file.

| # | Behaviour | Check | Result in both arms |
|---|---|---|---|
| 1 | A call between local qubes that the policy allows | `qrexec-client-vm a20-vault test.Where+local` | runs in `a20-vault` |
| 2 | A call the policy denies | `test.Where+localdeny` | "Request refused" |
| 3 | `allow target=` between local qubes | `test.Where+localredir` | runs in `a20-drop` |
| 4 | A call to dom0 | `qrexec-client-vm dom0 test.WhoAmI+local` | runs in dom0 |
| 5 | Stock `qubes.GetDate` with the default target | `qrexec-client-vm @default qubes.GetDate` | exit code 0 |
| 6 | Stock file copy between local qubes | `qvm-copy-to-vm a20-drop file` | file in `a20-drop` |
| 7 | `@dispvm`, the caller's default disposable template | `qrexec-client-vm @dispvm test.Where+dvm` | runs in a new disposable |
| 8 | `@dispvm:<template>` | `qrexec-client-vm @dispvm:a20-dvm test.Where+dvmnamed` | runs in a new disposable |
| 9 | A direct call to a RemoteVM | `qrexec-client-vm a20-vault-remote test.Where+direct` | runs in `a20-vault` |
| 10 | A call relayed from a RemoteVM to a local qube | `qrexec-client-vm --source-qube=a20-work-remote a20-vault test.Where+b1` | runs in `a20-vault`, source `a20-work-remote` |
| 11 | File copy to a RemoteVM without a prompt, as in `TC_10_RemoteVM` | `qvm-copy-to-vm a20-drop-remote file` | file in `a20-drop` |
| 12 | An `ask` rule with a local qube picked in the dom0 prompt | `test.Where+localask`, `a20-drop` typed | runs in `a20-drop` |
| 13 | The project's test suite | `./run-tests` | passes, see below |

Item 12 is in the `G4` prompt logs of each arm.

## Unit tests and lint

Run in containers on a build host. Logs: [`logs/unit/`](logs/unit/).

| Check | `main` (`af105736`) | Fix commit (`96ed0514`) |
|---|---|---|
| `./run-tests` in a Fedora 41 container | 404 passed | 407 passed |
| `pytest qrexec/tests/policy` in the project's CI image (Fedora 45) | 131 passed | 134 passed |
| `black -l80 --check` on the two changed files | | clean |
| `pylint qrexec/policy/parser.py` | 10.00/10 | 10.00/10 |

The three new tests, in three arms: on `main` with only the tests added, 3 failed; on the fix commit, 3 passed; on the fix commit with `qrexec/policy/parser.py` reverted, 3 failed.

In the CI image, 47 tests of the GTK prompt (`qrexec/tests/gtkhelpers.py`, `qrexec/tests/rpcconfirmation.py`) fail on untouched `main` and on the fix alike: Fedora 45 loads icons in a sandboxed helper that does not start inside this container. That is why the full suite was also run in Fedora 41, where all tests pass.

## Setup

Two private nested Qubes OS 4.3.2 systems under QEMU/KVM on one lab host. KSM was on at the host. Nothing measured here depends on timing or memory accounting.

One system plays both sides, the way `TC_10_RemoteVM` in qubes-core-admin does (`qubes/tests/integ/misc.py`): `a20-vault` and `a20-drop` are AppVMs, and `a20-vault-remote` and `a20-drop-remote` are RemoteVMs with `relayvm=a20-relay` and `transport_rpc=test.Relay`. [`setup/test.Relay`](setup/test.Relay) is that test's relay script, unchanged. `a20-work-remote` is how "the other side" sees the caller.

For the runs across two systems, the first system also has RemoteVMs `air-vault` and `air-drop` with `transport_rpc=qubesair.SSHProxy`. [`setup/qubesair.SSHProxy`](setup/qubesair.SSHProxy) is the script from `doc/qrexec-remotevm.rst`, unchanged, and the relay qube's `~/.ssh/config` sends every host to the second system's relay, as that page suggests. The second system has qubes `air-vault` and `air-drop`, a relay `air-relay` running `sshd`, and a RemoteVM `a20-work` for the caller. Both systems use QEMU's user-mode network, so the SSH connection runs through a small TCP forwarder on the lab host ([`setup/rendezvous.py`](setup/rendezvous.py)); SSH itself runs end to end between the two relay qubes.

Policies: [`setup/policy-calling-system.policy`](setup/policy-calling-system.policy), [`setup/policy-second-system.policy`](setup/policy-second-system.policy). The prompt was driven with real key presses sent to the virtual machine's keyboard through QMP ([`setup/qtype.py`](setup/qtype.py)), and each screenshot is a QMP dump of the whole screen taken before Enter was pressed.

Versions are in [`logs/environment/`](logs/environment/): dom0 `qubes-core-qrexec-4.3.15-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, Xen 4.19.6, kernel 6.18.64-1; template `fedora-44-xfce` with `qubes-core-qrexec-4.3.15-1.fc44`. `qubes-dom0-update --check-only` with the security-testing repository enabled listed only a newer kernel as pending.

The RPMs were built in a Fedora 41 container from the repository's spec files, with the Qubes R4.3 dom0 repository for build dependencies ([`setup/rpm-inner.sh`](setup/rpm-inner.sh), [`logs/rpm-build/`](logs/rpm-build/)). Installing and removing them: [`setup/swap-rpm.sh`](setup/swap-rpm.sh); each `install.txt` shows the package versions, `rpm -V` and the hash of the installed `parser.py`. After arm 3, `rpm -V` is clean and the hash is the original one.

## Rerun it

[`rerun-kit/`](rerun-kit/) runs in dom0 of any Qubes OS 4.3 system. It creates four small qubes and three RemoteVMs named `rvtest-*` and one policy file, `29-rvtest.policy`, which names only those qubes.

```
bash repro-setup.sh      # qubes, relay script, policy
bash repro-run.sh        # prints RESULT: FAIL on 4.3.15, RESULT: PASS with the fix
bash repro-cleanup.sh    # removes everything again
```

## Not covered

- A system running packages built from `main` (4.4). `main` was covered by unit tests only.
- Two machines on a real network. Both systems were virtual machines on one host.
- Debian-based relay qubes, a GuiVM other than dom0, and Windows qubes.
- Calls whose source is a RemoteVM and whose rule is `ask`. They are refused today for another reason (issue #10913) and this change does not touch that.

Not changed by this fix: a call relayed for a RemoteVM to dom0 reaches the dom0 service with the relay qube as its source (cases B1 and B2 in each `remotevm-cases.txt`). That is a separate, smaller problem, recorded in this tracker under `proofs/advisory-20-remotevm-dispvm-live-verdicts/`.

## Files

| Path | Content |
|---|---|
| `patches/` | the fix for `main` and for 4.3 |
| `logs/three-arm-sequence/` | regression test and UUID case on official, fixed and official packages, one sequence |
| `logs/arm1-stock/`, `logs/arm2-fixed/`, `logs/arm3-reverted/` | all cases per arm, including the second system's side (`*.b.txt`) |
| `logs/arm1b-stock-rebuild/` | control: 4.3.15 rebuilt without the fix |
| `logs/limits-official/` | limits of the problem on the official package |
| `logs/rerun-kit-on-second-system/` | the rerun kit from scratch on the second system, three arms |
| `logs/unit/`, `logs/rpm-build/`, `logs/environment/` | unit tests and lint, RPM builds, versions |
| `screenshots/` | the dom0 prompt in each arm, whole screen |
| `setup/`, `rerun-kit/` | every script and policy file used; `setup/LAB-SETUP.md` says how the two systems were prepared |
