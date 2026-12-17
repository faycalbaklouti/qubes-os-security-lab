# OpenBSD template, drop 1: every qube listens for SSH on all addresses and pf lets inbound connections in

Kind: bug, mid (a default that is weaker than a Linux qube's). No break was shown, so this is not a security
claim. Kept as a tracker note; not submitted to the project.

## What a user would not expect

A qube made from the template runs `sshd` on `0.0.0.0:22` and `[::]:22`, and its pf rules are OpenBSD's stock
ones, which pass everything. The net qube the OpenBSD qube is attached to can open TCP connections into it. A Linux
qube drops new inbound connections from its net qube.

Nobody can log in as shipped: `root` and `user` have `*` as password and no authorized key. It turns into a real
door the moment a tester gives `user` a password (password login is on) or adds a key, and until then the SSH
daemon's pre-login code is reachable by a net qube that Qubes treats as untrusted. `sshd` is OpenBSD's install
default; nothing in the template turns it off.

Other qubes behind the same net qube cannot reach it: Qubes' forwarding rules block that, and the test confirms it.

The SSH host keys are made on the template's first boot and stay in its root volume, so every qube made from the
template presents the same host keys (the key files in the app qube carry the template's first-boot time).

## How to see it

In the image: `/etc/rc.conf.local` has no `sshd_flags=NO` (stock `/etc/rc.conf` has `sshd_flags=` , which means
on), and `/etc/pf.conf` is the stock file (`block return` followed by `pass`).

Live, nested Qubes OS 4.3.2 lab, an app qube made as in step 3 of the tester guide, attached to a Linux network
qube of our own, with a Linux app qube beside it for comparison:

```
obsd-test# netstat -ln -f inet | grep LISTEN
tcp          0      0  127.0.0.1.25           *.*                    LISTEN
tcp          0      0  *.22                   *.*                    LISTEN
obsd-test# pfctl -sr
block return all
pass all flags S/SA
block return in on ! lo0 proto tcp from any to any port 6000:6010
...
obsd-test# sshd -T | grep -i -E '^(listenaddress|passwordauth|permitrootlogin)'
ListenAddress [::]:22
ListenAddress 0.0.0.0:22
PermitRootLogin prohibit-password
PasswordAuthentication yes

(in the network qube) connect to 10.137.0.27:22       # the OpenBSD qube
CONNECTED
first line: SSH-2.0-OpenSSH_10.6
(in the network qube) connect to 10.137.0.27:8000     # a listener the user started with nc -l 8000
CONNECTED
(in the network qube) ping -c 2 10.137.0.27
2 packets transmitted, 2 received, 0% packet loss

(in the network qube) connect to 10.137.0.26:8000     # the Linux qube, python3 -m http.server 8000 listening
[rc=124]                                              # no answer until the 8 s timeout
(in the network qube) ping -c 2 10.137.0.26
2 packets transmitted, 0 received, 100% packet loss
linux-test# nft list chain ip qubes input
		type filter hook input priority filter; policy drop;
		counter packets 15 bytes 844

(in the Linux qube) connect to 10.137.0.27:22         # qube to qube through the network qube
[rc=124]
```

## The change, tried on the running qube

Two settings in the image recipe close it. Neither was built into an image here; both were applied to the running
qube and probed again.

`/etc/pf.conf`:

```
set skip on lo
block return
pass out
```

and `sshd_flags=NO` in `/etc/rc.conf.local` (`rcctl disable sshd` in the recipe's chroot).

```
obsd-test# printf "set skip on lo\nblock return\npass out\n" | pfctl -f - && pfctl -sr
block return all
pass out all flags S/SA

(in the network qube) connect to 10.137.0.27:22
bash: connect: Connection refused
(in the network qube) connect to 10.137.0.27:8001     # nc -l 8001 listening in the OpenBSD qube
bash: connect: Connection refused
(in the network qube) ping -c 2 10.137.0.27
2 packets transmitted, 0 received, +2 errors, 100% packet loss

obsd-test$ ftp -V -o /dev/null https://www.openbsd.org/ && echo https-ok
https-ok
obsd-test$ host -W 3 openbsd.org | head -1
openbsd.org has address <public-ip>
obsd-test# /usr/local/sbin/qubes-sync-time; echo "time sync rc=$?"
time sync rc=0

obsd-test# rcctl stop sshd; netstat -ln -f inet | grep LISTEN
tcp          0      0  127.0.0.1.25           *.*                    LISTEN
tcp          0      0  *.8001                 *.*                    LISTEN      # the test listener
```

What still worked with the stricter rules: HTTPS and DNS from the qube, `qvm-run` (qrexec does not use the
network), the clock pull from dom0. (Ping to the Internet does not work from any qube in this lab, Linux ones
included, so it says nothing here.) The updates proxy listens on loopback, which the rules skip. The net qube
script replaces the main ruleset when it starts, so the stricter default does not get in its way.

## A third setting of the same kind: ntpd

The shipped `/etc/rc.conf.local` also leaves OpenBSD's `ntpd` on (its configuration names `pool.ntp.org`,
`time.cloudflare.com`, and `<public-ip>` and `www.google.com` for TLS time constraints). The agent stops it at every
boot outside the clock qube and writes `ntpd_flags=NO`, which sticks in the template after its first complete boot.
An app qube made before that boot starts `ntpd` each time it starts. In the check it sent nothing: `ntpd` was
stopped 8 s before the interface got its address (`logs/21-live-ntpd-check.log`). `ntpd_flags=NO` in the image
would make that independent of timing.

## Evidence

- `logs/02-image-inspect.log`: `rc.conf.local`, `rc.conf` defaults, `pf.conf`, accounts.
- `logs/12-live-template.log`, `logs/13-live-appvm.log`: listening sockets, rules, `sshd -T`, the probes.
- `logs/15-live-inbound-fix.log`: the same probes after the change.
- Tier: image and live (nested Qubes OS 4.3.2, KSM on at L0). The change was tried at run time only.
