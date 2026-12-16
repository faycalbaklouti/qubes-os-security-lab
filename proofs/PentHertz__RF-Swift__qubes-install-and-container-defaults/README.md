# RF Swift on Qubes OS: the install stays in the template, and the default container gets the qube's input devices

RF Swift's Qubes OS guide runs its install script in a template and says that the RF Swift binary won't stay there. In this run the release RPM, installed in a template the way the script installs it, did stay: an AppVM based on that template had `/usr/bin/rfswift` 4.1.1. The RPM carries no signature. RF Swift created a container with its default settings, from a stand-in Alpine image. The container shared the network of the qube, had no SELinux separation and got the input devices of the qube, `/dev/uinput` among them. RF Swift set no user for it, so it ran as root, the default user of that image.

The test showed no effect outside the RF Swift template and its AppVM. So these are bugs and hardening notes, not a security issue. The [audit notes](../../docs/audits/exp-u52-2026-12-14.md) give the verdict.

## What the guide says

The [Qubes OS guide](https://rfswift.io/docs/guide/qubes-os/), read again on 16 December 2026, gives the template "network access temporarily". It then runs the install script from the `main` branch:

```sh
curl -fsSL "https://raw.githubusercontent.com/PentHertz/RF-Swift/refs/heads/main/get_rfswift.sh" | sh
```

The next sentence is: "The RF Swift binary and images will not persist in the TemplateVM." For containers the guide advises: "Privileged mode: enable it to use the X11 display and USB devices."

## Setup

| Item | Value |
|---|---|
| RF Swift | release 4.1.1, `rfswift-4.1.1-1.x86_64.rpm`; source `main` at `52c5281`, still the head on 16 December 2026 |
| Qubes OS | 4.3.2 in a nested test machine under KVM, `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1, on 14 December 2026 |
| KSM | on at the host that runs the test machine; no result here depends on memory or timing |
| Template | a clone of `fedora-44-xfce`, named `rfswift-template` in the logs |
| AppVM | `rfswift`, based on that template |
| Container image | `alpine:latest`, tagged `myrfswift:latest` as a stand-in; no RF Swift image was pulled |

The SHA-256 of the release RPM, as log 1 prints it:

```text
ff0119723d8c126932001f98de573e97094e896611403626649a6c3245392908  <workdir>/rfswift-4.1.1-1.x86_64.rpm
```

## How the run went

1. Log 1: in the template, install Podman and then the release RPM with `dnf`. As read from the install script, it [checks this RPM against the checksum file of the release][rf-verify] and [installs it with `dnf`][rf-install]. The run didn't execute the script itself.
2. Log 2: create the AppVM, look for the binary, and run `rfswift host qubes` and `rfswift host qubes setup --yes`. Then create a container with the default configuration and inspect it with `podman inspect`.
3. Log 3: run the setup again under a terminal, check the guard for qubes without passwordless root, read two settings of `sys-usb`, and remove the test qubes.

## Results

| Check | Result | Log |
|---|---|---|
| Signature of the release RPM | `rpm -Kv` prints only `Header SHA256 digest: OK` and `Payload SHA256 digest: OK`, with no signature line | 1 |
| Binary in an AppVM of the template | `/usr/bin/rfswift`, `rfswift version 4.1.1` | 2 |
| Default `config.ini` | `privileged = false`, `network = host`, and a device list with `/dev/input`, `/dev/vcsa`, `/dev/tty0` to `/dev/tty2` and `/dev/uinput` | 2 |
| `podman inspect` of the container | `"Privileged": false`, `"NetworkMode": "host"`, `"SecurityOpt": ["label=disable"]`, devices such as `/dev/uinput` and `/dev/vcsa`, and binds for `/dev/input`, `/dev/bus/usb`, `/dev/snd` and `/tmp/.X11-unix` | 2 |
| Inside the container | `uid=0(root)`, the default user of the image, since RF Swift set none (`"User": ""`); SELinux label `system_u:system_r:spc_t:s0`; `/dev/uinput` present | 2 |
| `sys-usb` | `memory` 300 and `maxmem` 0 before the setup and after the cleanup | 2, 3 |

RF Swift announces the SELinux change itself, in log 2:

```text
[i] SELinux is enforcing: SELinux separation is disabled for this container (label=disable) so it can use its workspace, the display and the USB devices. Opt out with [container] selinux_label = keep.
```

Its Qubes check, in log 3, states the boundary:

```text
  ✓  Root in the qube               passwordless (qubes-core-agent-passwordless-root): the qube is the security boundary
```

## Not shown

- The first log ends during the RPM transaction. The binary in the AppVM, in log 2, shows that the install finished.
- RF Swift's code calls `xhost local:root`. In the run that call failed, because the qube had no X display: `unable to open display ":0"`.
- One check tried to read a host file of the qube from a container started through the rootful Podman socket. It got `Permission denied`.
- The guard check of log 3 couldn't read its own output (`JSONDecodeError`), so the guard for qubes without passwordless root wasn't tested.
- Privileged mode, which the guide advises, and a real RF Swift image were not tested.
- No escape from a container was tried.
- A check of the Docker Hub images for signatures left no log, so nothing here relies on it.

## Files

| File | Content |
|---|---|
| [logs/1-template-install.log](logs/1-template-install.log) | template clone, `rpm -Kv` and the installs in the template |
| [logs/2-appvm-setup-and-container.log](logs/2-appvm-setup-and-container.log) | the AppVM, RF Swift's Qubes setup, the default container and its inspection |
| [logs/3-setup-under-pty-and-cleanup.log](logs/3-setup-under-pty-and-cleanup.log) | the setup under a terminal, the guard check, `sys-usb` and the cleanup |

## Names and edits

The logs replace the unique names of the run with the names of the guide: `rfswift-template` for the template, `rfswift` for the AppVM and `rftest` for the container. The host name is replaced with `<test-host>` and the work path with `<workdir>`.

Log 2 has two more edits. One NUL byte, which ends the SELinux label that `/proc/self/attr/current` prints, is replaced with a line break, so that GitHub shows the file as text. The two escape bytes of terminal control codes are shown as `^[`. Nothing else was changed.

Lines that start with `===` or `---` are labels that the test script printed before each step. Some of them say what its author expected, for example `PROOF ROOTFUL PODMAN SOCKET EQUALS HOST ROOT WITHOUT SUDO`. The lines after a label are the output, which in that case ended with `Permission denied`.

[rf-verify]: https://github.com/PentHertz/RF-Swift/blob/52c5281099878528698dc42eb29803e6b2cec356/get_rfswift.sh#L2290-L2299
[rf-install]: https://github.com/PentHertz/RF-Swift/blob/52c5281099878528698dc42eb29803e6b2cec356/get_rfswift.sh#L2114-L2123

Models used: test runs by Gemini 4 Neon, verification by Gemini 4 Neon, review by Claude Opus 5.5, check of the guide on 16 December and page by Claude Opus 5.5.

Written with AI assistance.
