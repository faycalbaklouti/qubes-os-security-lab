# OpenBSD template, tester drop 1: the install returns success when the first start times out, and `qvm-run` then fails

The template install returns success when the template's first start times out, and it leaves a template that dom0 cannot talk to. dom0 removes the `qrexec` feature of the new template in that case. In the first run the template then started, but the next `qvm-run` failed until the feature was set by hand.

This happened on the slow host of the first run. On bare metal the same start took about 40 seconds, and the template kept the feature. It is a usability bug in the guide, tagged `[bug:low]`, and not a security issue. A second gap in the guide is at the end of this page: `qvm-copy` as the normal user needs a Qubes service that the guide does not mention.

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, SHA-256 `5feb8e4c...90e2`, installed from the project's repository as the tester guide says |
| First run | Qubes OS 4.3.2 in a KVM virtual machine. dom0 has `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`, Xen 4.19.6-7 and kernel 6.18.64-1. |
| Second run | Bare-metal Qubes OS 4.3.2 with the same Qubes packages. The global `default_qrexec_timeout` of dom0 was at its stock value of 60. The template's own limit was not logged. |

KSM was on at the KVM host of the first run, and that host was busy, so its start times are far from those of real hardware. An OpenBSD qube needed 166 to 263 seconds to start there, in six starts. A seventh start, of the template, did not finish within a limit of 240 seconds ([log](../Nio692001__qubes-bsd-guests__openbsd-drop1-update-check/logs/first-run-16a-update-attempt-aborted.log)). KSM was off on bare metal.

## How to reproduce

Use a test system where the template needs longer to boot than dom0 waits. Download `qubes-template-openbsd-8-8.0.1-1.noarch.rpm` and the release key from the drop 1 release, and check that the package has this SHA-256:

```text
5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2  qubes-template-openbsd-8-8.0.1-1.noarch.rpm
```

Then, in dom0:

```sh
qvm-template --keyring RPM-GPG-KEY-qubes-bsd-guests install --name openbsd-8 qubes-template-openbsd-8-8.0.1-1.noarch.rpm
qvm-features openbsd-8 qrexec
qvm-prefs openbsd-8 memory 2048
qvm-prefs openbsd-8 qrexec_timeout 240
qvm-start openbsd-8
qvm-run -p -u root openbsd-8 uname -a
```

The bare-metal run installed that way. The first run installed from the project's repository with `qvm-template install openbsd-8` on 14 December 2026, before drop 2 was released.

## Observation

The install in the first run, from [first-run-10-install.log](logs/first-run-10-install.log). The download progress lines are left out here:

```text
$ time qvm-template install openbsd-8
Downloading 'qubes-template-openbsd-8-0:8.0.1-1'...
Installing template 'openbsd-8'...
[rc=0] elapsed 670 s
```

The install output has no error. The `qubesd` journal in dom0 has the reason, in the same log:

```text
ERROR: vm.openbsd-8: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-openbsd-8.log for details
```

The feature list after the install has no `qrexec` line. Then the next commands of the guide, from [first-run-11-guide-as-written.log](logs/first-run-11-guide-as-written.log):

```text
$ qvm-start openbsd-8
[rc=0]
qvm-start returned after 9 s
$ qvm-ls --raw-data --fields NAME,STATE openbsd-8
openbsd-8|Running
[rc=0]
$ timeout 60 qvm-run -p -u root openbsd-8 uname -a
2026-12-14 11:32:31.884 qrexec-client[292733]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.openbsd-8: No such file or directory
[rc=125]
$ qvm-features openbsd-8 qrexec
[rc=1]
```

The template was then shut down, and the feature was set by hand:

```text
$ qvm-shutdown --wait --timeout 180 openbsd-8
[rc=0]
shutdown took 19 s
$ qvm-features openbsd-8 qrexec 1
[rc=0]
```

The next start of the same template took 172 seconds and succeeded ([first-run-12-template.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-12-template.log)).

| Check | First run, slow host | Second run, bare metal |
|---|---|---|
| start during the install | timed out | worked |
| `qrexec` feature afterwards | missing | set |
| message from the install | none | post-install service failed |
| `qvm-run` afterwards | fails | works |

In the first run dom0 gave up after 120 seconds. That was the template's own default limit, while the global default of that system was 600. On bare metal the start during the install took about 40 seconds: `qubesd` logged the start at 13:46:43, and the template committed its features at 13:47:23. A later boot there, with 2048 MB of memory, took 25 seconds.

## Cause

`qvm-template` runs a post-install step in dom0. The function is `call_postinstall_service` in `qvm_template_postprocess.py`. It sets `qrexec` on the new template, starts it, and deletes the feature again when the start fails. That is Qubes behavior. In the first run the OpenBSD template took longer to start than dom0 allowed.

The tester guide expects the harmless message `qubes.PostInstall service failed` at this point and names the start-up time as its likely cause. The bare-metal run does not fit that explanation. There the start succeeded within the limit, the template kept all its features, and the message still appeared. The audit did not look into why the service call failed there.

## What would help

A check in the guide, after the install step, would cover the slow case. When the install returns, the template is halted, as the install log shows. This command prints `1` when the feature is set:

```sh
qvm-features openbsd-8 qrexec
```

If it prints nothing and the `qubesd` journal in dom0 has the start error shown above (`journalctl -t qubesd`), set the feature again before the first start:

```sh
qvm-features openbsd-8 qrexec 1
```

A template that was already started without the feature has to be shut down first, with `qvm-shutdown --wait --timeout 180 openbsd-8`. The first run did that after its first `qvm-run` had failed, and the next start worked ([template log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-12-template.log)).

Or the guide can tell testers to install with `--skip-start`, and to set the memory, the start-up time and the `qrexec` feature before the first start. The second run installed that way twice on a virtualized system, and the template then started in 122 and 128 seconds. The audit did not check which features dom0 holds after such an install.

## The second gap: `qvm-copy` as the normal user

Check 4 of the guide copies a file out of the OpenBSD qube. As shipped, that fails for the normal user in both runs:

```text
$ qvm-run -p obsd-test echo from-openbsd > ~/note.txt; qvm-copy --without-progress ~/note.txt; echo "qvm-copy rc=$?"
doas: doas is not enabled, /etc/doas.conf: No such file or directory
EOF
qvm-copy rc=1
```

It works after a Qubes service is switched on in dom0 and the qube is restarted. For a qube named `obsd-test`:

```sh
qvm-service obsd-test qubes-user-doas on
```

The copy then ended with exit code 0, and the file arrived in the Linux qube in both runs. The guide does not mention the service.

With the service on, the root shell that was tried, `doas -n /bin/ksh -c id`, was still refused with `Operation not permitted` in both runs. In the first run another qrexec call through `doas` was refused the same way, and the wrapper rejected a bad target name.

## Tester drop 2

Drop 2 was read from its image and source, and not installed ([drop 2 check](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md)). Its template configuration has the same entries as drop 1, and none of them sets a start-up time. So whether its first start fits into dom0's limit is open.

Its setup script for user calls now counts a missing service key as on in app qubes and disposables with a GUI that provide no network. Its release notes say that the calls are on by default in app qubes. So `qvm-copy` as the normal user probably works in a drop 2 app qube with a GUI, without switching the service on. That was not tested.

## What was not tested, and one open point

- Whether the start fits into the limit on slower real hardware. One bare-metal machine was tried.
- The proposed guide text.
- In the first run the template showed 120 as its default `qrexec_timeout`, while the global default of that system was 600. The audit did not look into why. On bare metal the template's own value was not logged.

## Files

- [logs/first-run-10-install.log](logs/first-run-10-install.log): guide steps 1 and 2, the state before and after, the `qubesd` error and what the install changed in dom0.
- [logs/first-run-11-guide-as-written.log](logs/first-run-11-guide-as-written.log): the failing `qvm-run`, then the manual fix.
- [scripts/first-run-install.sh](scripts/first-run-install.sh): the dom0 script behind the install log.
- [first-run-14-filecopy.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-14-filecopy.log), last section, and [first-run-18-services-on.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-update-check/logs/first-run-18-services-on.log): `qvm-copy` as the user without and with the service.
- [second-run-04-bare-metal-complete.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/second-run-04-bare-metal-complete.log), tests 1 and 2, and the section "qvm-copy as user & Clean filecopy".
- [second-run-05-full-update.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-05-full-update.log) and [second-run-03-update-right-after-boot.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-03-update-right-after-boot.log): the two installs with `--skip-start`.

The script is kept as it ran on a throwaway test system. Don't run it on a system you use: it changes files in dom0 and installs a template with a fixed name.

Qube names in the logs are role names. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
