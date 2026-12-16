# OpenBSD template, tester drop 1: qubes listen for SSH, and the packet filter lets inbound connections in

A qube made from the template accepts TCP connections from its net qube. `sshd` listens on all addresses, and the packet filter is OpenBSD's stock rule set. It passes inbound connections, except TCP to ports 6000 to 6010. A Linux qube beside it did not answer the same probes to a listener and to ping.

The accounts with a login shell have locked password fields, and no key is authorized. No login was attempted, and the tests show only that the ports can be reached. So this is tagged `[bug:mid]` and not as a security issue. Once a tester sets a password for `user` or adds a key, the net qube could attempt logins. The tests did not cover that case.

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, SHA-256 `5feb8e4c...90e2` |
| First run | Qubes OS 4.3.2 in a KVM virtual machine. dom0 has `qubes-core-dom0-4.3.53`, and the Linux qubes use `fedora-44-xfce`. |
| Second run | Bare-metal Qubes OS 4.3.2 with the same packages |
| Qubes | An OpenBSD app qube and a Linux app qube, both attached to a Linux net qube made for the test |

KSM was on at the KVM host in the first run, so its boot times are not representative. KSM was off on bare metal, where the OpenBSD qube booted in 26 seconds.

## How to reproduce

In the OpenBSD qube, as root:

```sh
netstat -ln -f inet | grep LISTEN
pfctl -sr
sshd -T | grep -i -E '^(listenaddress|passwordauthentication|permitrootlogin)'
```

In the net qube, with the address of the OpenBSD qube in place of `OBSD_IP`:

```sh
timeout 8 bash -c 'exec 3<>/dev/tcp/OBSD_IP/22 && echo CONNECTED && { read -t 4 -r line <&3; echo "first line: $line"; }'
ping -c 2 -W 3 OBSD_IP
```

## Observation

Before any change, an excerpt from [first-run-15-inbound-probes.log](logs/first-run-15-inbound-probes.log). The OpenBSD qube is `10.137.0.27`, the Linux qube `10.137.0.26`:

```text
$ qvm-run -p -u root obsd-test pfctl -sr; netstat -ln -f inet | grep LISTEN
block return all
pass all flags S/SA
block return in on ! lo0 proto tcp from any to any port 6000:6010
block return out log proto tcp all user = 55
block return out log proto udp all user = 55
tcp          0      0  127.0.0.1.25           *.*                    LISTEN
tcp          0      0  *.22                   *.*                    LISTEN
[rc=0]
$ (in test-net) connect to 10.137.0.27:22
CONNECTED
first line: SSH-2.0-OpenSSH_10.6
[rc=0]
$ qvm-run -p obsd-test nc -l 8000 < /dev/null > /dev/null 2>&1 & sleep 2; netstat -ln -f inet | grep "\.8000 "
tcp          0      0  *.8000                 *.*                    LISTEN
[rc=0]
$ (in test-net) connect to 10.137.0.27:8000
CONNECTED
first line: 
[rc=0]
$ (in test-net) ping -c 2 10.137.0.27
2 packets transmitted, 2 received, 0% packet loss, time 1009ms
```

The same probes against the Linux qube, with a listener on port 8000. The command that starts the listener is left out:

```text
$ (in test-net) connect to 10.137.0.26:8000
[rc=124]
$ (in test-net) ping -c 2 10.137.0.26
2 packets transmitted, 0 received, 100% packet loss, time 1016ms
```

| Probe from the net qube | OpenBSD qube | Linux qube |
|---|---|---|
| TCP to port 22 | connected, SSH banner | not tried |
| TCP to a listener the user started | connected | no answer until the 8 second limit |
| ping | 2 of 2 answered | 0 of 2 answered |

The effective `sshd` settings in the qube, from the other log in this folder:

```text
ListenAddress [::]:22
ListenAddress 0.0.0.0:22
PermitRootLogin prohibit-password
PubkeyAuthentication yes
PasswordAuthentication yes
```

The image has no password hash. Its three accounts with a login shell have a locked password field, and every `authorized_keys` file has 0 bytes. Another qube behind the same net qube could not connect to port 22. Its attempt ended at the time limit (`[rc=124]`).

The bare-metal run repeated the probes with the same results. It also started a second OpenBSD qube from the same template, and both qubes had the same ED25519 host key fingerprint. The image contains no host key. In the first run the key files are dated 11:35, during the template's first complete boot between 11:32 and 11:37. So a qube probably gets the host keys that its template made at that boot.

## The changes that were tried

Two changes were tried on the running qube, and the qube was probed again after the first one. Neither was built into an image.

The first change loaded a rule set of three lines with `pfctl`:

```text
set skip on lo
block return
pass out
```

The second change stopped the daemon with `rcctl stop sshd`. The persistent forms were not tried. They would be the same three lines in `/etc/pf.conf`, and `sshd_flags=NO` in the local rc configuration file.

After the first change, with the start of a listener on port 8001 left out:

```text
$ qvm-run -p -u root obsd-test printf "set skip on lo\nblock return\npass out\n" | pfctl -f - && pfctl -sr
block return all
pass out all flags S/SA
[rc=0]
$ (in test-net) connect to 10.137.0.27:22
bash: connect: Connection refused
bash: line 1: /dev/tcp/10.137.0.27/22: Connection refused
[rc=1]
$ (in test-net) connect to 10.137.0.27:8001
bash: connect: Connection refused
bash: line 1: /dev/tcp/10.137.0.27/8001: Connection refused
[rc=1]
$ (in test-net) ping -c 2 10.137.0.27
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms
```

With the stricter rules the qube still fetched a page over HTTPS and resolved a name, and a clock sync run by hand succeeded. `qvm-run` kept working, because qrexec does not use the network. After `rcctl stop sshd`, only the local mail daemon and the test listener were still listening.

The bare-metal run made both changes before it probed again, and both connections were refused. Its check of outbound traffic is not usable. It aimed at a port on the net qube itself and got `No route to host`, probably because a Linux net qube rejects connections from its clients.

## Tester drop 2

Drop 2 was installed and tested live in two runs, each on Qubes OS 4.3.2 in a KVM virtual machine. KSM was on at both KVM hosts, and no result here depends on timing or memory. Each run made an app qube from the template as shipped, behind a Fedora 44 net qube without an uplink of its own.

In both runs the net qube reached the app qube's SSH daemon and a listener started by the normal user. The second run, from [drop2-app-qube-checks.log](logs/drop2-app-qube-checks.log), lines 78 and 79:

```text
net qube -> B:22 CONNECTED, first bytes b'SSH-2.0-OpenSSH_10.6\r\n'
net qube -> B:8001 CONNECTED, first bytes b'TEST02-USER-LISTENER-OK\n'
```

The daemon listened on all IPv4 and IPv6 addresses, and the packet filter held OpenBSD's stock rules (same log, lines 50 to 64). The first run got the same banner and reached a user listener too ([app-qube-continued.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/app-qube-continued.log), line 67, and [usb-read-and-listener.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/usb-read-and-listener.log), line 14).

In the second run the template made its keys at its first boot, at 06:11 ([drop2-template-checks.log](../Nio692001__qubes-bsd-guests__openbsd-base-errata/logs/drop2-template-checks.log), lines 71 to 85). The app qube showed the same ED25519 key, from a file with the same time (lines 45 to 47 of the app qube log):

```text
256 SHA256:2PJdGJhYcFPq450bZM3dZHzLmldX8OqUzU4OevXPrl4 root@obsd-img5b (ED25519)
-rw-------  1 root  wheel  411 Dec 15 06:11 /etc/ssh/ssh_host_ed25519_key
```

All app qubes from that installed template will present this key.

In the first run the app qube had loaded extra rules that drop inbound IPv6 on its uplink, apart from neighbor discovery, router advertisements, echo replies and ICMPv6 errors ([app-qube.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/app-qube.log), lines 114 to 128). The second run's check showed only the stock rules. It probably ran before the network setup had loaded the extra ones. Neither run sent an IPv6 probe.

The image still has locked password fields, empty `authorized_keys` files and no host key ([image-inspection.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/image-inspection.log), lines 7 to 21). No login was attempted, so the tag stays `[bug:mid]`.

## What was not tested

- A login attempt. None was made.
- A qube whose user has a password or an authorized key.
- IPv6. `sshd` listens on `[::]:22` too, and no IPv6 probe was sent.
- TCP port 22 of the Linux qube.
- The persistent form of the two changes, and an image built with them.

The shipped configuration also leaves OpenBSD's `ntpd` on. The agent stopped it before the network setup script logged the address of the qube, in the one boot that was checked. That check is with the [checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md).

## Files

- [logs/first-run-15-inbound-probes.log](logs/first-run-15-inbound-probes.log): the probes before and after the change, beside the Linux qube, and what the qube had sent since boot.
- [logs/first-run-13-app-qube.log](logs/first-run-13-app-qube.log): the app qube as made in step 3 of the tester guide, with its services, sockets, rules, `sshd -T`, accounts and the first probes.
- [scripts/first-run-app-qube.sh](scripts/first-run-app-qube.sh) and [scripts/first-run-inbound-probes.sh](scripts/first-run-inbound-probes.sh): the dom0 scripts behind those logs. They ran from `/root/audit` in dom0, and the app qube script reads the in-qube command list there as `guest-check.sh`. Its published copy is `first-run-guest-check.sh` in the [folder of checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md).
- [second-run-04-bare-metal-complete.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/second-run-04-bare-metal-complete.log), sections "inbound exposure before fix", "shared host key across second AppVM" and "runtime fix & outbound check".
- [first-run-02-image-inspection.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/first-run-02-image-inspection.log): `rc.conf.local`, the stock `pf.conf`, the accounts and the SSH files in the image.
- [first-run-11-guide-as-written.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-install-timeout/logs/first-run-11-guide-as-written.log): the template's first complete boot, between 11:32 and 11:37.
- [logs/drop2-app-qube-checks.log](logs/drop2-app-qube-checks.log): drop 2, second run. It has the host key, sockets and rules of the app qube, the probes from the net qube, and `qvm-open-in-vm` as root and as user. Its script is [scripts/drop2-app-qube-checks.sh](scripts/drop2-app-qube-checks.sh).
- The first drop 2 run's logs are with the [drop 2 checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/README.md).

The scripts are kept as they ran on a throwaway test system. Don't run them on a system you use: they create, start and change qubes with fixed names. The qubes were removed in a separate step, in the [cleanup log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-19-cleanup.log).

Qube names in the logs are role names. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change. The drop 2 logs were prepared as the [drop 2 notes](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/README.md#how-the-logs-were-prepared) say.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, drop 2 live runs by Gemini 4 Neon and Claude Opus 5.5, drop 2 live text by Claude Opus 5.5 with review by GPT 6.3 Astra.

Written with AI assistance.
