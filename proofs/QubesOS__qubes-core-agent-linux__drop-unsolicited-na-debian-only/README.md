# The Debian agent package turns on an IPv6 option that the Fedora package leaves out

The Debian package of the Qubes agent sets an IPv6 option that tells the kernel to drop unsolicited neighbor advertisements, and the Fedora package doesn't. The option is `drop_unsolicited_na`. In the tested qubes it was 1 on Debian 13 and 0 on Fedora 44. The setting was added in 2017 "by default", but it sits in a file that only the Debian install target installs. This is a low-priority bug (`bug:low`) with no security impact shown. It was not sent upstream, and a search found no report of it.

## Setup

| What ran | Where | KSM | Versions |
|---|---|---|---|
| Settings read in two qubes, second run | Qubes OS 4.3.2 in a virtual machine | on at its host | dom0 `qubes-core-dom0` 4.3.53, qubes on kernel 6.18.64-1.qubes.fc41 |
| Settings of two firewall qubes, first run | Qubes OS 4.3.2 on bare metal | off | dom0 `qubes-core-dom0` 4.3.53, Xen 4.19.6-7 |
| File lists of the published packages | a build host, no qube | not applicable | the packages named below |

In both runs the Debian 13 qubes had `qubes-core-agent` 4.3.48-1+deb13u1 and the Fedora 44 qubes `qubes-core-agent` 4.3.48-1.fc44. The second run was done independently of the first, by another model. No result on this page depends on timing or memory accounting.

## Result

| | Debian 13 qube | Fedora 44 qube |
|---|---|---|
| `net.ipv6.conf.all.drop_unsolicited_na` | 1 | 0 |
| `net.ipv6.conf.default.drop_unsolicited_na` | 1 | 0 |
| `net.ipv6.conf.lo.drop_unsolicited_na` | 1 | 0 |
| `/etc/sysctl.d/80-qubes.conf` | present, owned by `qubes-core-agent` | absent |

These are the values of the second run. The file holds one line:

```text
net.ipv6.conf.*.drop_unsolicited_na = 1
```

The first run compared two firewall qubes that were built the same way, one from each template. Their settings differ in the same way, also for `eth0` and for the interface of the connected client. That comparison is [`walk-diff.txt`](../QubesOS__templates__debian13-reruns/logs/net/walk-diff.txt) in the record of the Debian reruns.

The file lists of the published 4.3.48 packages agree. `/etc/sysctl.d/80-qubes.conf` is in the Debian packages only, as the [package comparison](../QubesOS__templates__debian-minimal-gnome-comparison/package-comparison/compare-agent-packages.log) shows.

## Why Fedora doesn't get it

| Commit | Authored | What it did |
|---|---|---|
| [`70bbc792`][c2014] | 26 September 2014 | installs `network/80-qubes.conf` from the Debian install target |
| [`20d9a0bb`][c2017] | 5 December 2017 | "network: drop unsolicited IPv6 neighbor advertisements by default": adds the setting to that file |
| [`cae4590a`][c2022] | 15 October 2022 | moves the other settings of the file into `81-qubes.conf.optional`, which both packages ship |

[c2014]: https://github.com/QubesOS/qubes-core-agent-linux/commit/70bbc792
[c2017]: https://github.com/QubesOS/qubes-core-agent-linux/commit/20d9a0bb
[c2022]: https://github.com/QubesOS/qubes-core-agent-linux/commit/cae4590a

Today the Debian install target is still the only one that [installs the file][makefile]. The RPM build [runs another target][spec] and doesn't list the file.

This is probably an oversight. The subject of the 2017 commit says "by default", and nothing in it is about Debian.

[makefile]: https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/Makefile#L272-L274
[spec]: https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/rpm_spec/core-agent.spec.in#L490

## Why no security impact is claimed

With the setting at 0, an unsolicited neighbor advertisement can update an entry that already exists in the neighbor table of the qube. No run sent such a packet. Three things in the configuration, read and not attacked, speak against an effect across qubes:

- Each connected qube has its own point-to-point interface in its net qube, so it can only advertise on its own link.
- `accept_untracked_na` is 0 in both templates, so an advertisement creates no new entry.
- The anti-spoofing table of the net qube accepts packets from a client interface only with the address assigned to it.

On the uplink side, Qubes treats the outside network as untrusted in any case. The IPv4 counterpart, `drop_gratuitous_arp`, is 0 in both templates.

## Check your own system

```sh
sysctl net.ipv6.conf.all.drop_unsolicited_na
```

In the tested versions it printed 1 in a Debian 13 qube and 0 in a Fedora 44 qube.

## Related reports

On 14 December 2026, a GitHub search for the name of the setting found nothing in the Qubes issue tracker or repositories ([`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log)).

## Not tested

- No neighbor advertisement was sent in any run. The runs read settings and package contents.
- Templates other than `debian-13-xfce` and `fedora-44-xfce`.
- A change that installs the file for Fedora. Where the line should live is for the maintainers to decide.

## Names in the logs

The test qubes had unique names on test systems that other tests share. The logs show the qubes of the second run as `check-deb` and `check-fed`. In the comparison of the first run, `test-fwd` is the Debian firewall qube and `test-fwf` the Fedora one. Host names were replaced in the same way. Nothing else was changed. The log of the second run holds the header of its run log and the section for this finding.

## Files

- [`logs/second-pass/sysctl-and-package.log`](logs/second-pass/sysctl-and-package.log): the values, the file and its owner in both qubes.
- [`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log): the search for existing reports.
- The comparison of the first run and the package comparison are in the two records linked above.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
