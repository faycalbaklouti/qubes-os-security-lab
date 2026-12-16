# Stubdomain kernel 6.6.44 in Qubes OS 4.3: network and USB path checks, and a 6.6.164 test build

The R4.3 stubdomain kernel, Linux 6.6.44, answers DHCP requests that the net qube wraps in 9 and 12 priority VLAN
tags. Built with Linux 6.18.62, the kernel of the development branch `main`, the R4.3 package answered them too.
Built with Linux 6.6.164, it stopped after eight tags.

The 6.6.164 build needs `xen_privcmd.unrestricted` on the kernel command line of the stubdomain, or an HVM doesn't
start. With the parameter, it passed the network, audio and USB attach checks below, on bare metal and on a nested
system. The USB detach was inconclusive on the nested system, and the bare-metal run stopped before the detach and
the service-qube check. The [audit notes](../../docs/audits/exp-u31-2026-12-14.md) give the verdicts. The tests
showed no security impact.

## Systems and packages

| | Nested system | Bare metal |
|---|---|---|
| Qubes OS dom0 | `qubes-core-dom0-4.3.53-1.fc41`, in a KVM virtual machine | `qubes-core-dom0-4.3.53-1.fc41` |
| Xen | `xen-hypervisor-4.19.6-7.fc41` | `xen-hypervisor-4.19.6-7.fc41` |
| Kernel samepage merging | on in the KVM host, off in dom0 | off |
| Boot ID | `7aba5961-e69f-4cd4-8182-d3122fcd2991` | `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d` |

These are single-run times, not performance measurements.

| Stubdomain package | Kernel | What it is |
|---|---|---|
| `xen-hvm-stubdom-linux{,-full}-4.3.4-1.fc41` | 6.6.44 | The shipped package |
| `...-4.3.4-1.labk66164.fc41` | 6.6.164 | Test build of the R4.3 package, with `CONFIG_CMDLINE="clocksource=tsc xen_privcmd.unrestricted"` |
| `...-4.3.4-1.labk66164nc.fc41` | 6.6.164 | The same build without `xen_privcmd.unrestricted`. Only the HVM with the emulated card ran with it. |
| `...-4.3.4-1.labk61862.fc41` | 6.18.62 | Test build of the R4.3 package with the kernel version of `main` |

The 6.18.62 package is not the 4.4.0 package of `main`. 
The build configurations are in [`build/`](build/). The runs log the SHA-256 sums of the installed stubdomain
kernels, and the last run on each system installs the shipped package again.

Each run used unique names. In the published logs and scripts, the role names below replace them,
`LAB-RUN` replaces the run marker, and `LABMSD0001` replaces the serial number of the USB test device. Host names
of the lab are replaced too, and so are paths that contain them or the run name. Three logs are excerpts, listed
under [Files](#files). Apart from these replacements, the files are as recorded.

| Qube | Role |
|---|---|
| `test-net` | Net qube of the HVMs. It also exported the USB test device, as sys-usb would, and received the audio. |
| `test-hvm-emu` | HVM that keeps the emulated rtl8139 network card. It boots a small Linux guest that gets its address by DHCP from the stubdomain. It uses the standard stubdomain kernel. |
| `test-hvm-pv` | HVM from the `fedora-44-xfce` template, with PV drivers, `audio-model=ich6` and `stubdom-qrexec=1`. It uses the full stubdomain kernel. |
| `test-svc-hvm` | Bare metal only. An HVM that provides networking in place of a service qube. |
| `sys-net`, `sys-usb` | Nested system only. Both service qubes use `virt_mode=hvm`. |

On bare metal, lines 42-62 of [`run_bare_metal.sh`](scripts/run_bare_metal.sh) create the four test qubes. The
nested runs used test qubes that existed before them, and the topology logs list their settings. For example,
line 123 of [`nested-topology-6.6.164-pv.log`](live/nested-topology-6.6.164-pv.log) gives the template of the PV
HVM. Line 80 of [`nested-topology-6.6.164-no-param-emu.log`](live/nested-topology-6.6.164-no-param-emu.log) shows
the rtl8139. The stubdomain of a qube is `<name>-dm`, and dom0 keeps its console log in
`/var/log/xen/console/guest-<name>-dm.log`.

## 1. Priority VLAN tags

The probe, [`net_tester.py`](scripts/net_tester.py), runs as root in `test-net`. It sends DHCP discover frames on
the backend interface of the stubdomain, `vif<stubdomain ID>.0`. The frames carry 0, 2, 8, 9 and 12 priority tags
(802.1Q, VLAN ID 0), and a last frame carries none. For each frame, the probe waits 2.2 seconds for an offer (line
67 of the script). The runner counts the `udhcpd: sending OFFER` lines in the console log of the stubdomain before
and after.

| Stubdomain kernel | System | 9 and 12 tags | New offers | Lines |
|---|---|---|---|---|
| 6.6.44, shipped | bare metal | answered | 6 | [`bare-metal-run.log`](live/bare-metal-run.log) 60-66 |
| 6.6.164, test build | bare metal | no answer | 4 | [`bare-metal-run.log`](live/bare-metal-run.log) 137-143 |
| 6.6.44, shipped | nested | answered | 6 | [`nested-four-arms.log`](live/nested-four-arms.log) 69-75 |
| 6.6.164, test build | nested | no answer | 4 | [`nested-four-arms.log`](live/nested-four-arms.log) 203-209 |
| 6.18.62, test build | nested | answered | 6 | [`nested-6.18.62-probe.log`](live/nested-6.18.62-probe.log) 165-171 |
| 6.6.44, shipped package installed again | nested | answered | 6 | [`nested-revert-arm.log`](live/nested-revert-arm.log) 65-71 |

Every kernel answered the frames with 0, 2 and 8 tags and the last frame without tags.

Lines 63-66 of the bare-metal log, with 6.6.44:

```text
case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=True yiaddr=10.137.0.22
case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=True yiaddr=10.137.0.22
case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.22
stock_offers_delta=6 (before=1 after=7)
```

Lines 140-143, with 6.6.164:

```text
case=depth9_drop  depth=9  xid=0x31000009 frame_len=322 got_offer=False yiaddr=None
case=depth12_cve  depth=12 xid=0x3100000c frame_len=334 got_offer=False yiaddr=None
case=depth0_post  depth=0  xid=0x310000ff frame_len=286 got_offer=True yiaddr=10.137.0.22
k66164_offers_delta=4 (before=1 after=5)
```

To repeat the check, use an HVM that keeps the emulated network card, and copy `net_tester.py` into its net qube.
In dom0, look up the stubdomain ID and the MAC address of the HVM, and count the offers so far:

```sh
xl domid <HVM>-dm
qvm-prefs <HVM> mac
grep -c "udhcpd: sending OFFER" /var/log/xen/console/guest-<HVM>-dm.log
```

In the net qube, as root:

```sh
python3 net_tester.py vif<STUBDOM_ID>.0 <HVM_MAC>
```

Then count the offers in dom0 again. With 6.6.44, every case will print `got_offer=True`, and the count will grow
by six. With a kernel that has the limit, the 9 and 12 tag cases will print `got_offer=False`, and the count will
grow by four.

Notes on these runs:

- The 6.18.62 run in `nested-four-arms.log` stopped because the runner saw no DHCP ACK
  within 160 seconds (line 290, the last line). In [`nested-6.18.62-probe.log`](live/nested-6.18.62-probe.log),
  the stubdomain kernel started at 16:14:12 (line 3). The stubdomain sent the ACK at 16:55:28 (line 117), about 41
  minutes later. The probe then ran on that same qube.
- The console of the 6.18.62 build shows an empty `Kernel command line:` at line 43 of that log. But the
  configuration of the build sets the parameter (line 374 of [`test-6.18.62-std.config`](build/test-6.18.62-std.config)),
  and the 6.6.164 build prints `clocksource=tsc xen_privcmd.unrestricted` there. The delay and the empty command
  line remain unexplained.
- The net qube's kernel refused to send the script's first 6-byte frame (`errno=22`). So short
  frames weren't tested this way.
- A Linux HVM with PV drivers has this network path only while it boots, until the guest unplugs the emulated card.
  In [`nested-topology-stock-pv.log`](live/nested-topology-stock-pv.log), the network device of the stubdomain was
  connected at the polls 19.7 and 25.2 seconds after the start. At the next poll, 98.0 seconds after the start, the
  stubdomain had no network device (lines 7-9). The exact time is unknown. That boot was slow:
  `qvm-start` gave up on the qrexec agent after 600 seconds (line 11). Bare metal wasn't timed.

## 2. The privcmd parameter

The same nested HVM ran 6.6.164 first with the parameter, then without it.

Without the parameter, QEMU in the stubdomain reports an ioreq server creation failure at lines 4-6 of
[`nested-6.6.164-no-param-dm-console.log`](live/nested-6.6.164-no-param-dm-console.log):

```text
[2026-12-14 15:39:19] Kernel command line: clocksource=tsc 
[2026-12-14 15:39:19] NET: Registered PF_PACKET protocol family
[2026-12-14 15:39:20] qemu: warning: xen: failed to create ioreq server
```

The guest then answered neither ping nor the test shell, at lines 142-144 of
[`nested-topology-6.6.164-no-param-emu.log`](live/nested-topology-6.6.164-no-param-emu.log):

```text
2 packets transmitted, 0 received, 100% packet loss, time 1026ms

Ncat: TIMEOUT.
```

With the parameter, the console in [`nested-topology-6.6.164-emu.log`](live/nested-topology-6.6.164-emu.log) shows
`Kernel command line: clocksource=tsc xen_privcmd.unrestricted` at line 79. The guest got its lease, answered ping,
and printed its address through the control shell, at lines 130-146.

The parameter belongs to the fix for XSA-482, "Linux privcmd driver can circumvent kernel lockdown", row 482 of the
[XSA table](../QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit/xsa-table-549.md). The 6.6 branch
has that fix from 6.6.130 on, in two commits listed in [`privcmd-version-check.log`](source/privcmd-version-check.log).
The driver's 6.6.129 history has neither commit ([`kernel-recheck.log`](source/kernel-recheck.log)). The
first commit, `1879319d790f`, restricts privcmd in an unprivileged domU to hypercalls against the domain it serves
as device model. The second, `1dacf6b3718a`, adds the `unrestricted` parameter, which lifts that limit unless the
kernel is locked down. Only the parameter differed, so the restriction likely explains QEMU's failure.

In these runs, the toolstack passed an empty command line to the stubdomain kernel, as `Command line: ` at line 88
of the no-param topology log shows. So the kernel used only `CONFIG_CMDLINE` from `linux/config/05-base`, as line 4
of the console excerpt above shows. That is `clocksource=tsc` on `release4.3`. On `main` it is
`clocksource=tsc xen_privcmd.unrestricted`. The parameter came with commit `75aa467` ("Update to Linux 6.18.62"),
as [`stubdom-repo-heads.log`](source/stubdom-repo-heads.log) shows. The HVM's device model arguments carry the
parameter too, at lines 78-79 of the no-param topology log. But they carry it in the `-append` argument, which is
the command line of the guest kernel.

## 3. Regression checks of the 6.6.164 build

These checks used 6.6.164 with the parameter. They cover what the stubdomain serves besides the
network path under test.

| Check | Nested system | Bare metal |
|---|---|---|
| HVM with the emulated card: DHCP lease, ping from the net qube | Pass: lease after 22 s, 0% loss | Pass: lease after 3 s, 0% loss |
| Fedora HVM with PV drivers: the stubdomain shows state -1 for its network device after boot, the PV network of the guest works, ping to the gateway | Pass | Pass |
| Audio: the guest plays a 440 Hz tone through `ich6`, QEMU and the PulseAudio vchan module of the stubdomain to `test-net` | Pass: `peak=19999 est_freq_hz=440.0` | Pass: `peak=19999 est_freq_hz=440.0` |
| USB: `qvm-usb attach` of a USB disk from `test-net`, the guest reads the test marker from it | Pass | Pass |
| USB: `qvm-usb detach` | Inconclusive: `qvm-usb ls` after the detach still listed the device as attached | Not run |
| Service qubes start as HVMs and answer `qvm-run` | Pass: `sys-net`, `sys-usb` | Not run |
| Shipped package installed again, `rpm -V` clean | Yes | Yes |

The emulated-card row comes from lines 156-194 of [`nested-four-arms.log`](live/nested-four-arms.log) and lines
102-135 of [`bare-metal-run.log`](live/bare-metal-run.log). The other rows come from lines 66-170 of
[`nested-regressions.log`](live/nested-regressions.log) and lines 163-233 of the bare-metal log. On the nested
system, lines 117-118 of [`run_regressions.sh`](scripts/run_regressions.sh) run the detach and then the listing,
which is line 134 of the log. The tone lasts 2.5 seconds, set at lines 8-11 of
[`gen_tone.py`](scripts/gen_tone.py).

On bare metal, the guest printed the USB test marker at line 219. Then the shell in
the guest reported a syntax error in the command string that the script sent to it (lines 185-199 of
`run_bare_metal.sh`), at line 220:

```text
/bin/bash: line 15: syntax error near unexpected token `;'
```

The script stops on the first failure. Its exit handler restored the shipped package (line 221).
So neither the detach nor the check with `test-svc-hvm` ran there. The other bare-metal results come from before
the error.

## 4. Source and machine-code checks

| Upstream fix | 6.6.44 | 6.6.164 | 6.18.62 | First 6.18.y with it |
|---|---|---|---|---|
| `d3ff07f5acc5` "net: limit priority VLAN untag depth" (CVE-2026-99805) | missing | present (6.6.163) | missing | 6.18.63 |
| `b10c986f1769` "net: prevent receive header offset overflow during decapsulation" (CVE-2026-143522) | missing | present (6.6.164) | missing | 6.18.67 |
| `2ab833a16a82` "usbip: validate number_of_packets in usbip_pack_ret_submit()" (CVE-2026-31607) | missing | present (6.6.136) | present | 6.18.62 or earlier |
| `93ccaf1c26e2` "xen/netfront: don't leak the skb when xennet_fill_frags() fails" (CVE-2026-99057) | missing | present (6.6.160) | present | 6.18.62 or earlier |

Hashes identify upstream commits. Parentheses give the first fixed 6.6.y release, from the
`release` column of the fix table, whose `commit` column holds the stable backports. Tags before 6.18.62 weren't
checked. The VLAN and xen-netfront rows come from the last part of
[`verifier-search-and-tag-checks.log`](source/verifier-search-and-tag-checks.log). The headroom row comes from
[`headroom-check.log`](source/headroom-check.log), and the usbip row from
[`verifier-kernel-tag-checks.log`](source/verifier-kernel-tag-checks.log). For the two network limits, the last
column comes from [`stable-6.18-check.log`](source/stable-6.18-check.log).

The usbip check appears in the disassembly in [`disasm-usbip-full.log`](source/disasm-usbip-full.log). The
6.6.44 kernel copies the packet count of the reply into the URB unchecked (lines 76-77):

```text
ffffffff812151dd:	8b 57 20             	mov    0x20(%rdi),%edx
ffffffff812151e0:	89 96 9c 00 00 00    	mov    %edx,0x9c(%rsi)
```

The 6.6.164 test build zeros negative counts and counts above the URB's original count (lines
193-198):

```text
ffffffff8121e760:	8b 57 20             	mov    0x20(%rdi),%edx
ffffffff8121e763:	85 d2                	test   %edx,%edx
ffffffff8121e765:	78 08                	js     0xffffffff8121e76f
ffffffff8121e767:	3b 96 9c 00 00 00    	cmp    0x9c(%rsi),%edx
ffffffff8121e76d:	7e 07                	jle    0xffffffff8121e776
ffffffff8121e76f:	31 d2                	xor    %edx,%edx
```

The 6.6.44 listing is of a rebuild from the R4.3 sources, whose file the log names at line 3. The 6.6.164 listing
is of the kernel extracted from the test package, named at line 120. On the bare-metal host, the verification
checked that the shipped full kernel is 6.6.44 and contains `vhci_hcd`, at lines 32-36 of
[`verifier-search-and-tag-checks.log`](source/verifier-search-and-tag-checks.log). The boot ID and packages of that
host are the last lines of [`verifier-kernel-tag-checks.log`](source/verifier-kernel-tag-checks.log).

[`fix-table.csv`](source/fix-table.csv) has one row for each of the 6,591 commits in `v6.6.44..v6.6.164` that
change networking code, xen-netfront included, or USB/IP code. Its `built_std` and `built_full` columns say whether
each kernel flavor compiles the changed code. The `reach_std` and `reach_full` columns say who can drive that code,
by the call graph of the first pass:

- `N`: the net qube
- `G`: the guest, through the emulated network card
- `U`: sys-usb, over USB/IP
- `-`: none of these three

These counts exclude 427 commits for bugs introduced after 6.6.44 (column `bug_added_after_6.6.44`):

| | Standard kernel | Full kernel |
|---|---|---|
| Commits that change a file the kernel compiles | 799 | 805 |
| Of these, reached from `N`, `G` or `U` | 218 | 222 |
| Of the reached ones, with a CVE | 121 | 123 |

## Files

The runs, in `live/`:

- `bare-metal-run.log`: the VLAN check with the shipped package and with the 6.6.164 build that has the parameter,
  then the regression checks, on bare metal.
- `nested-four-arms.log`: the VLAN check on the nested system with 6.6.44 and 6.6.164, and the start of the 6.18.62
  run.
- `nested-6.18.62-probe.log`: the 6.18.62 check, lines 8-194 of the recording. The other lines show the
  load of the host and the files of the test run, which don't belong to the check.
- `nested-revert-arm.log`: the VLAN check after the shipped package was installed again.
- `nested-regressions.log`: the regression checks on the nested system.
- `nested-topology-*.log`: the domains, network devices, device model arguments and console of each HVM, per
  package. The script that wrote them is not part of the record.
- `nested-6.6.164-no-param-dm-console.log`: stubdomain console output without the privcmd parameter.

The `no-param` logs are of the build without the privcmd parameter.

The scripts, in `scripts/`:

- `net_tester.py`: the VLAN probe
- `run_net_tests.sh`: the nested VLAN test runner
- `run_regressions.sh`: the nested regression test runner
- `run_bare_metal.sh`: the bare-metal test runner
- `usb_gadget.sh`: the USB test disk in `test-net`
- `gen_tone.py`: the test tone that the guest plays
- `audio_rx.py`: the receiver in `test-net` that measures the tone

The source checks, in `source/`:

- `verifier-repo-checks.log`: the checks of the stubdomain repository by the verification. It keeps lines 1-57 of
  its log. The rest lists file paths of the lab and a check of earlier submissions.
- `verifier-kernel-tag-checks.log`: the checks of the kernel tags by the verification, and the packages on the
  bare-metal host.
- `verifier-search-and-tag-checks.log`: the verifier's searches for earlier reports and further tag checks.
  It omits lines 29-147, which quote first-pass logs in this folder.
- `stubdom-repo-heads.log`: the branch heads of the stubdomain repository on 15 December 2026, and the commit that
  added the privcmd parameter on `main`.
- `headroom-check.log`: the receive headroom limit at the three kernel tags.
- `privcmd-version-check.log`: the first 6.6.y with the privcmd parameter, and its two commits.
- `stable-6.18-check.log`: the first 6.18.y with each of the two network limits.
- `clean-paths-check.log`: the R4.3 sources behind the user-space items of the audit notes, checked on 16 December
  2026. It also has the pinned submodules, the lines of the libvirt template that choose the full kernel, and the
  dom0 code that sends a USB attach to the stubdomain.
- `kernel-recheck.log`: the privcmd commits at 6.6.129 and 6.6.130, and the spanning tree state of a new bridge.
- `netfront-diffs.txt`: the xen-netfront changes in `v6.6.44..v6.6.164`.
- `disasm-usbip-full.log`, `disasm-netfront-usbip.log`: the disassembly.
- `fix-table.csv`: the fix table.

The kernel configurations, in `build/`: the shipped 6.6.44 standard and full flavors, and the standard flavor of
the 6.6.164 and 6.18.62 test builds.

## Not tested

- Frames with enough tags to wrap a 16-bit header offset, the case the upstream fix describes.
- A USB/IP reply with a larger packet count, and an overlong receive chain.
- Any attempt to crash or corrupt the stubdomain.
- A Windows HVM. The emulated-card case used the small Linux guest.
- The 4.4.0 package of `main`.

Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
