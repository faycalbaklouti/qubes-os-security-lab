# Traces: the recorded console output behind the findings

Each trace exists in two forms with the same content:

- a **`.txt`** file you can read in the browser, and
- a **`.cast`** file you can replay in a terminal with [asciinema](https://asciinema.org).

Play one from a clone of this repository:

```bash
asciinema play traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast
```

For **traces 01 to 04** and **traces 11 to 23**, the `.cast` files were generated from the `.txt` console logs with evenly spaced timing for terminal replay. They carry the same text line by line, not screen recordings of the original session timing. Read the `.txt` file when you want to check a detail.

**Traces 05 to 10** (added in the second review pass on 30 November 2026) are direct terminal recordings made with asciinema in the live lab; each `.txt` file is the same output with carriage returns removed. In trace 05 the lab's throwaway WireGuard keys are replaced by `<redacted>`.

## Index

**Correction:** [Trace 20](20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt) never executed its claimed pre-fix model; its `.cast` only replays the same invalid text. [What failed and how to check](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md).

| # | What it shows | Where it was recorded | Read | Replay |
|---|---|---|---|---|
| 01 | A qube whose only firewall rule is `drop` reaches the network after `qubes-firewall` is stopped or restarted, and reaches nothing once the workaround is installed. Packet captures taken inside `sys-net`. | Live Qubes OS 4.3.2 lab, updated from `current` and `security-testing` | [`.txt`](01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) | [`.cast`](01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast) |
| 02 | Split-GPG: the test suite passing after the fix, including the checks that `--trusted-key` and unsafe trust models are refused. | Build of the patched source on the lab host, real GnuPG 2.4.4 | [`.txt`](02-split-gpg-stack-oob-and-trustdb-poisoning.txt) | [`.cast`](02-split-gpg-stack-oob-and-trustdb-poisoning.cast) |
| 03 | Clipboard: an excerpt of the test harness log before and after the fix. | Sanitizer build of the dom0 GUI daemon source on the lab host | [`.txt`](03-gui-daemon-stale-clipboard-and-memory-leak.txt) | [`.cast`](03-gui-daemon-stale-clipboard-and-memory-leak.cast) |
| 04 | dom0 memory manager: the installed code raising `OverflowError` on a 310-digit value. | dom0 of the live Qubes OS 4.3.2 lab | [`.txt`](04-qmemman-310-digit-dom0-freeze.txt) | [`.cast`](04-qmemman-310-digit-dom0-freeze.cast) |
| 05 | VPN guide #35168 (namespace kill switch): client traffic leaves outside the tunnel after the VPN qube's net qube is changed; 0 leaked lines with the fix. | Live Qubes OS 4.3.2 lab, second pass; `tcpdump` in `sys-net` | [`.txt`](05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) | [`.cast`](05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.cast) |
| 06 | VPN guide #19141, GUI firewall method: DNS queries and a ping leak with the tunnel stopped; 0 with the fail-closed setup. | Live lab, second pass | [`.txt`](06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt) | [`.cast`](06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.cast) |
| 07 | The same as 06, after a restart of the VPN qube. | Live lab, second pass | [`.txt`](07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt) | [`.cast`](07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.cast) |
| 08 | VPN guide #19141, strict command-line method: no leak with the tunnel stopped. | Live lab, second pass | [`.txt`](08-live-vpn-guide-19141-strict-command-line-method.txt) | [`.cast`](08-live-vpn-guide-19141-strict-command-line-method.cast) |
| 09 | Preloaded disposables keep the old firewall after their template's firewall is tightened; the old workaround fails and the corrected one works. | Live lab, second pass; `tcpdump` in `sys-net` and the test server's log | [`.txt`](09-live-preloaded-disposables-keep-old-firewall.txt) | [`.cast`](09-live-preloaded-disposables-keep-old-firewall.cast) |
| 10 | **`H05A-01`**: A named disposable loses its template's inherited `drop` rule after `qubesd` restarts (`0 accept`, traffic reaches server); saving the rule directly on the disposable keeps it blocked. | Live Qubes OS 4.3.2 lab, second/third pass | [`.txt`](10-live-named-disposable-firewall-after-qubesd-restart.txt) | [`.cast`](10-live-named-disposable-firewall-after-qubesd-restart.cast) |
| 11 | **`H05A-02`**: An `expire=+20` firewall rule survives `systemctl restart qubesd` — `qvm-firewall` hides it (`0 drop`) while `sys-firewall` QubesDB retains `0000 = action=accept` and pings succeed until rules are re-saved. | Live Qubes OS 4.3.2 lab, third pass (`latest` + `security-testing`) | [`.txt`](11-live-expiring-firewall-rule-survives-qubesd-restart.txt) | [`.cast`](11-live-expiring-firewall-rule-survives-qubesd-restart.cast) |
| 12 | **`H12-01` + `H12-02`**: Active TCP `dport=18080` conntrack entries survive `drop proto=tcp dstports=2000-20000` (ASCII string comparison), and an active ICMP echo stream continues receiving replies after full `0 drop` lockdown. | Live Qubes OS 4.3.2 lab, third pass (`latest` + `security-testing`) | [`.txt`](12-live-firewall-runtime-tightening-port-string-and-icmp.txt) | [`.cast`](12-live-firewall-runtime-tightening-port-string-and-icmp.cast) |
| 13 | **`H12-04`**: Upstream `sys-net` sends 3 packets through `sys-firewall` into dummy tunnel interface `wg_test0` (`group 0`; `packets 3 bytes 252` masqueraded to `10.200.0.1`); a broad test rule `iifgroup != 2 ct state new counter drop` drops them to `0` (**do not deploy `iifgroup != 2` in production**: breaks group-0 containers; see narrow `iifgroup 1` candidate). | Live Qubes OS 4.3.2 lab, third pass (`latest` + `security-testing`) | [`.txt`](13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) | [`.cast`](13-live-nftables-forward-missing-iifgroup2-vpn-injection.cast) |
| 14 | **`H05B-02` + `H05B-01`**: **Manually staged:** `untrusted` carrying leftover `backup-restore-mgmt` + `tag-created-vm-with` mints `pr-minted-test` with forged tags and `personal`'s duplicate IP (`10.137.0.10`), overwriting `sys-firewall` QubesDB from `action=drop` to `action=accept` only after dom0 manually removed its start-blocking `backup-restore-in-progress` tag and the child was started. **No malicious-archive chain ran.** | Live Qubes OS 4.3.2 lab, third pass (`latest` + `security-testing`) | [`.txt`](14-live-paranoid-restore-tag-escalation-and-dup-ip.txt) | [`.cast`](14-live-paranoid-restore-tag-escalation-and-dup-ip.cast) |
| 15 | **`H09-01`**: Live `h10-lab` vchan capture showing `29/48` non-zero `dom0` userspace stack/padding bytes leaked in the replicated 72-byte QubesDB `WRITE` header from a one-shot `qubesdb-write` call (not `/proc/<pid>/maps`-pinned). | Live Qubes OS 4.3.2 lab (`h10-lab`), third pass | [`.txt`](15-live-qubesdb-dom0-stack-aslr-leak.txt) | [`.cast`](15-live-qubesdb-dom0-stack-aslr-leak.cast) |
| 16 | **`H03-01`..`H03-04`**: Standalone Xvfb/unit mock checks (`0/1264` -> `1264/1264` border pixels on `200x120` `override_redirect`, `(-2, 0)` -> `(0, 28)` frame extents, `0xdeadbeef` uninit `transient_for`, forged mic count `1 -> 0`; `v4.3.18` and `main` `9d1dc96` share `do_shm_update` logic while differing by `+355/-21` lines across `xside.c`/`xside.h`/`mic.py`). | Standalone Xvfb + sanitizer/unit mocks (not a live `qubes-guid` capture), third pass | [`.txt`](16-gui-daemon-override-redirect-border-bypass-and-invariants.txt) | [`.cast`](16-gui-daemon-override-redirect-border-bypass-and-invariants.cast) |
| 17 | **`H10-01` + `H10-02`**: Live `dom0` `kernel-6.18.64-1.qubes.fc41.x86_64` kprobe/ftrace trace on a 750 ms `dm-delay` VBD (`xenbus_dev_release` + 2 matching `__unbind_from_irq` on local ports `582`/`583`, `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0`, `RECLAIMS=0`) plus standalone C mock ASan/UBSan pre-fix FAIL -> `-DFIX_APPLIED` post-fix PASS. | Live Qubes OS 4.3.2 dom0 (`h10-lab`, 750 ms `dm-delay` VBD) + standalone C mock, third pass | [`.txt`](17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt) | [`.cast`](17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.cast) |
| 18 | **Fourth pass — Xen `4.19.6` Ring -1 (`M5-01`..`03`, `W2-1-01`..`04`, `W22-01`/`02`/`04`)**: Standalone model/sanitizer observations across `ioreq` P2M UAF, HVM grant type-safety, `vcpu_time` UAF, compat `increase_reservation` `BUG_ON`, `soft_reset` refcount underflow, PoD superpage `BUG_ON`, and `x86_emulate` source claims (no saved run of the real Xen emulator). The original claim that all post-fix runs passed is **RETRACTED**. | Standalone models; post-fix models 02, 03 and 04 **also crashed** (runner defined FIXED, code expected PATCHED); no saved real Xen x86_emulate run | [`.txt`](18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) | [`.cast`](18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.cast) |
| 19 | **Fourth pass — Linux `6.18.64` Xen backends (`M4-01`..`05`)**: Standalone ASan/UBSan/TSan model outputs (not live/kernel patch tests) for `xen-netback` multi-queue `mcast` double-free, `xdp-headroom` infinite loop, `hash.cache.count` `BUG_ON`, `xen-pciback` teardown, and `xen-scsiback`. | Models plus deployed binary disassembly; original netback/pciback patches 16/17 now withdrawn | [`.txt`](19-asan-linux-61864-xen-netback-pciback-scsiback.txt) | [`.cast`](19-asan-linux-61864-xen-netback-pciback-scsiback.cast) |
| 20 | **INVALID PRE/POST EVIDENCE — original preserved:** `-DFIXED=0` and `-DFIXED=1` both selected `#ifdef FIXED`. All “PRE-FIX” sections print `[FIXED]`; no ASan failure was observed. [Reporter correction](../verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md). | Original model log unchanged; **not** proof of source-fixed drivers or an AppVM attack | [`.txt`](20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt) | [`.cast` replay of same text](20-asan-linux-61864-reverse-netfront-blkfront-usbip.cast) |
| 21 | **Fourth pass — Linux `6.18.64` dom0 Xen core (`W2-4-01`..`08`)**: ASan/UBSan/TSan toy models, not the actual patched driver sources, for `gntalloc`, `gntdev` (`mremap` / `delayed_work` / `dmabuf`), `evtchn` `BIND_STATIC`, `events_base.c` RCU-less `info_for_irq`, and `privcmd`. | Models and disassembly only; patch 22 withdrawn as unsafe/unbuilt | [`.txt`](21-asan-linux-61864-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.txt) | [`.cast`](21-asan-linux-61864-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.cast) |
| 22 | **Fourth pass — Userspace C & stubdom QEMU (`M1-XENSTORED-01/02`, `M2-01`..`04`, `M6-01`, `QSTUB-01`..`07`)**: Mixed ASan/UBSan source tests and models (NOT uniform before/after evidence for all subclaims) involving `tools/xenstored/*.c`, `qubes-guid` `parse_cmdline_prop`, `pacat-simple-vchan` + real `libpulse-mainloop-glib`, `libxenvchan`, `vchan-socket-proxy`, and QEMU stubdom defensive bounds; QSTUB-05 test FAILED TO LINK (`double_buffer_init` undefined), and xenstored patch 10 is withdrawn. | Mixed source/model results; inspect raw trace and failed link; not a compiled/deployed set of fixes | [`.txt`](22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) | [`.cast`](22-asan-xenstored-qubes-guid-pacat-vchan-qstub.cast) |
| 23 | **Fourth pass — Live `XEN-419-M5-01` on Qubes OS 4.3.2**: Live two-way same-MFN alias (`0x18000` <-> stale `0xfeff0`), cross-domain HVM read & write (`sys-usb` reads `0x13572468deadbeef` from `sys-net` and writes `0xfeedfacecafebeef`), real `sys-usb-dm` trigger (`STUBDOM_UAF_RC=0`), and lab-assisted dom0 userspace payload execution (`EXECVICTIM_RCE_RETURN ... rc=0x1337`, `/root/m501-rce/RCE_PROOF`). | Live Qubes OS 4.3.2 lab (`sys-usb-dm`, `sys-usb`, `sys-net`, `dom0`), fourth pass | [`.txt`](23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) | [`.cast`](23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.cast) |
| 24 | **Setuid GUI parser M2-01 — actual upstream source**: two ASan `heap-buffer-overflow WRITE of size 8` failures on unmodified upstream `9d1dc9648e7f` versus two clean passes after `git am`-ready patch 26. **Not a live setuid binary/RPM test; no root exploit demonstrated.** | `clang -Wall -Wextra -Werror -fsanitize=address,undefined` against actual upstream `gui-daemon/xside.c` parser and patch 26 | [`.txt`](24-real-source-setuid-gui-cardinal-overflow.txt) | n/a (non-live source regression) |
| 25 | **`M4-01` genuinely live pre-fix NetVM panic**, 2 December 2026: throwaway guest `m401-test` with a two-queue injector reached unpatched `m502-test` `6.18.64-1.qubes`; backend logged `list_del corruption`, `xenvif_tx_build_gops`, and `Kernel panic`. This published file is the first **88 unedited lines** from the original 96-line log; eight reboot lines containing a VM machine ID were omitted. Published SHA-256: `648a1e11f7014f4136a8f8f2c152a3fc0008fe97a153784aec3441c94a059851`; original lab file SHA-256: `56bb46ddb4ab110b461e0fac35426f5f3b23fd3c0114574f1ae8ff2d141c2d01`. **The post-fix lab file contains only a baseline line, not 10,000 clean rounds.** | Live Qubes OS 4.3.2, isolated throwaway NetVM; [source and limitations](../reproducers/fourth-pass/linux-xen-backends/m401-live/README.md) | [`.txt`](25-live-netback-m4-01-pre-fix-kernel-panic.txt) | n/a (original run has text only) |

Traces 01, 04, 05 to 15, and the live kprobe section of trace 17 come from the running Qubes OS 4.3.2 system (`latest` + `security-testing`). Traces 02, 03, 16, the sanitizer sections of trace 17, and traces 18 to 22 mix stand-alone C models, some source-linked sanitizer tests, disassembly, and even a failed link; they do NOT uniformly test the actual linked patches; trace 23 comes directly from the live Qubes OS 4.3.2 system (`sys-usb-dm`, `sys-usb`, `sys-net`, `dom0`); trace 24 is a real-source, non-live sanitizer regression; trace 25 is a genuine **pre-fix** live kernel panic in a dedicated throwaway NetVM, without a complete post-fix run.

## How to read trace 01

This is the console log of an automated test driver. It records the commands that were run inside qubes (lines starting with `Running '...' on sys-net`) and their output. It does not echo every command the driver ran in `dom0`.

Tested versions, from the header: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `xen-runtime-4.19.6-6.fc41` in `dom0`, and `qubes-core-agent-networking-4.3.48-1.fc44`, `nftables-1.1.6-2.fc44` in `sys-firewall`.

Path of the traffic: `personal` -> `sys-firewall` -> `sys-net`. The address `10.0.2.15` is `sys-net`'s own address in the lab network; all traffic leaves with it. `198.51.100.77` is a documentation address used as the target of the test packets.

| Lines | Step | Result |
|---|---|---|
| 6–12 | Service running, `personal` has the single rule `drop` | `0 packets captured` |
| 13–40 | After `qubes-firewall` was stopped. The rule list still shows `drop`. | 2 ping requests, 1 UDP test packet and a full HTTP exchange (`HTTP/1.1 200 OK`) leave `sys-net` |
| 41–48 | An unrelated connection that was already open and matched the broad `tcp port 80` filter | Not part of the test |
| 49–61 | Workaround installed, service stopped again | `0 packets captured` |
| 63–90 | Service restarted repeatedly while a test packet is sent every 50 ms | `9 packets captured` |
| 92–108 | A user firewall script that fails to install its kill switch | `qubes-firewall` still reports `active`; 1 test packet and an HTTP request get out |
| 110–165 | A drop rule added by hand while a connection is already established | All 28 packets still leave; the rule's counter stays at 0 |
| 167–210 | Extra checks | The IPv6 rule table as loaded in the firewall qube, then two errors from `dom0`: the memory-manager `OverflowError`, and a crash of `qrexec-policy-exec --path` |
| 211–232 | End of run | List of the lab's qubes, and a harmless timeout message from the driver |

Things to know:

- `PING: BLOCKED` at line 17 means the ping got no reply. The requests themselves did leave `sys-net` (lines 27–28).
- The step at lines 92–108 is labelled with forum guide #21172. The trace does not record the script that was run, so it is not proof about that guide. See [the guide audit](../advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md#a-note-on-the-live-capture).
- Section headings inside the trace use short labels from the first audit pass. `F1` is the firewall stop and restart leak, `F2` the failed user script, `F7` the established-connection fast path, `F9` the IPv6 rule file, and `M1` the memory manager.

What it supports: [firewall advisory](../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md), [dom0 denial-of-service advisory](../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md), and the test steps in [WORKAROUNDS.md](../advisories/WORKAROUNDS.md).

## How to read trace 02

- **Part 1 (lines 4–10)** is a three-line summary of what happens before the fix. It is not console output. The verbatim output from before the fix is in [`patches/split-gpg-evidence.md`](../patches/split-gpg-evidence.md).
- **Part 2 (lines 12–44)** is the verbatim output of `make -C src clean check` on the patched source (commit `1c1abb1`): the build, one memory test, and 13 trust-option checks, all `PASS`.

What it supports: [Split-GPG advisory](../advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

## How to read trace 03

This is an excerpt of the log printed by the clipboard test harness, first on the unpatched source and then on the patched source. Most lines are the daemon's own messages as the tests feed it late replies. The file ends in the middle of a line. For the full before and after results, use [`patches/gui-daemon-evidence.md`](../patches/gui-daemon-evidence.md).

What it supports: [clipboard advisory](../advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

## How to read trace 04

- **Part 1 (lines 4–10)** is the command and its output in `dom0` of the live lab, on the installed package `qubes-core-dom0-4.3.53`.
- **Part 2 (lines 12–13)** is a one-line summary of the behaviour after the fix. It is not console output.

What it supports: [dom0 denial-of-service advisory](../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).

## How to read trace 10 (`H05A-01`)

A direct live asciinema recording in the updated Qubes OS 4.3.2 lab (`qubes-core-dom0-4.3.53`, `qubes-core-agent-4.3.48`):

- **Baseline:** Creates disposable template `k2-dvm` with a single `0 drop` rule and named disposable `k2-named` from it. `qvm-firewall k2-named list` shows `0 drop`, `/var/lib/qubes/appvms/k2-named/firewall.xml` does not exist on disk, and `curl http://10.0.2.2:18080/dispfw-base` is blocked (`HTTP=000`, `0` listener hits, `0` `sys-net` tcpdump lines).
- **Before workaround:** After `systemctl restart qubesd`, `qvm-firewall k2-named list` silently flips to `0 accept`, and `k2-named` reaches the test server (`HTTP=200`, `1` listener hit, `12` `sys-net` tcpdump lines). (An unnamed preloaded disposable `disp2024` also flips to `0 accept` in `qvm-firewall`, while still blocked by `sys-firewall`'s previously written QubesDB entry.)
- **After workaround:** Explicitly saving `0 drop` directly onto `k2-named` writes `/var/lib/qubes/appvms/k2-named/firewall.xml`; after a second `systemctl restart qubesd`, `k2-named` retains `0 drop` and stays blocked (`HTTP=000`, `0` listener hits, `0` `sys-net` tcpdump lines).

What it supports: [named disposable firewall advisory](../advisories/01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md) and [WORKAROUNDS.md section 4](../advisories/WORKAROUNDS.md#4-named-disposables-losing-inherited-firewall-h05a-01).

## How to read trace 11 (`H05A-02`)

Live Qubes OS 4.3.2 console trace (`qubes-core-dom0-4.3.53`, `qubes-core-agent-4.3.48`):

- **Setup:** Configures `personal` (`10.137.0.10`) with `0 accept expire=+20` above `1 drop` (`sys-firewall` QubesDB holds `0000 = action=accept`, `0001 = action=drop`), then runs `systemctl restart qubesd` before the 20-second deadline and sleeps 25 seconds past expiration.
- **Before workaround:** `qvm-firewall personal list` hides the expired rule and displays **only `0 drop`**, yet `sys-firewall` QubesDB `/qubes-firewall/10.137.0.10/` still retains `0000 = action=accept`, and `ping -c 2 -W 2 -n 10.0.2.2` inside `personal` gets `2 received, 0% packet loss`.
- **After workaround:** Re-saving firewall rules on `personal` (`qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0`) updates `sys-firewall` QubesDB to `0000 = action=drop`, and the same `ping` gets `0 received, +2 errors, 100% packet loss` (`Packet filtered`).

What it supports: [expiring firewall rule advisory](../advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md) and [WORKAROUNDS.md section 5](../advisories/WORKAROUNDS.md#5-expiring-firewall-rules-expire-surviving-qubesd-restart-h05a-02).

## How to read trace 12 (`H12-01` and `H12-02`)

Live Qubes OS 4.3.2 console trace (`qubes-core-agent-4.3.48`, `qubes-core-dom0-4.3.53`):

- **Part A (`H12-01`):** With two TCP `dport=18080` conntrack entries (`[OFFLOAD]` and `ESTABLISHED ... [UNREPLIED]`; no post-tightening TCP payload transfer was sent in this trace) on `sys-firewall` for `personal` (`10.137.0.10`), `dom0` adds `drop proto=tcp dstports=2000-20000`. Because `qubesagent/firewall.py` compares port bounds as ASCII strings (`'2000' <= '18080'` is `False`), `sys-firewall` leaves both `dport=18080` conntrack entries unflushed while blocking a new `curl` (`HTTP=000`).
- **Part B (`H12-02`):** Starts `ping -i 0.4 -n 10.0.2.2` inside `personal`, then locks `personal` down to `0 drop`. The pre-existing `ping` stream continues receiving replies (`24 -> 30` lines, `icmp_seq=25..29`), while a fresh `ping` process (new ICMP echo ID) started immediately afterwards gets `0 received, 100% packet loss` (`Packet filtered`).

What it supports: [runtime firewall tightening advisory](../advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md) and [WORKAROUNDS.md section 7](../advisories/WORKAROUNDS.md#7-runtime-firewall-tightening-leaving-active-tcpudp-and-icmpgre-flows-open-h12-01-and-h12-02).

## How to read trace 13 (`H12-04`)

Live Qubes OS 4.3.2 console trace (`qubes-core-agent-networking-4.3.48`, `nftables 1.1.6`):

- **Setup:** Lists stock `ip qubes forward` (`policy accept;`, no `iifgroup 1` drop) and `postrouting` (`masquerade`) on `sys-firewall` (`10.138.38.122`), creates dummy tunnel interface `wg_test0` (`10.200.0.1/24`, default `group 0`, despite the comment in line 41 saying `group 1`), and attaches an egress accounting counter `trace_out` matching `oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2`.
- **Before mitigation:** Upstream `sys-net` routes `10.200.0.2/32` via `10.138.38.122` and sends 3 pings. `sys-firewall` forwards and NAT-masquerades all 3 onto `wg_test0` (`counter packets 3 bytes 252`).
- **After temporary broad test rule:** Inserting `nft insert rule ip qubes forward iifgroup != 2 ct state new counter drop` and resetting `trace_out`, the same 3 pings from `sys-net` leave the counter at `counter packets 0 bytes 0` (**do not deploy `iifgroup != 2` in production**: it drops intentional group-0 container/hotspot traffic; see the [narrow `iifgroup 1` candidate](../verification/maintainer-triage/candidates/11320/README.md)).

What it supports: [user-created VPN ProxyVM forwarding advisory](../advisories/03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md) and [WORKAROUNDS.md section 6](../advisories/WORKAROUNDS.md#6-upstream-netvm-packet-injection-into-proxyvm-tunnels-h12-04).

## How to read trace 14 (`H05B-02` and `H05B-01` — manually staged & `dom0`-assisted)

Live Qubes OS 4.3.2 console trace (`qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`) demonstrating **separate, manually assisted** effects (**not** an unassisted malicious backup archive; `dispvm.py` never adds `backup-restore-mgmt` to benign restored VMs):

- **Part A (`H05B-02`):** After `dom0` **manually** staged `backup-restore-mgmt` and `tag-created-vm-with` (`created-by-dom0 backup-restore-in-progress anon-gateway`) on `untrusted`, `untrusted` called `admin.vm.Create.AppVM+fedora-44-xfce` (`rc=0`), creating `pr-minted-test` stamped with forged `created-by-dom0`, `backup-restore-in-progress`, and `anon-gateway` tags (`AdminExtension.on_tag_add` at `qubes/ext/admin.py:212-220`), then set `netvm=sys-firewall` (`rc=0`).
- **Part B (`H05B-01`):** `personal` (`10.137.0.10`) was locked down to `0 drop`. From inside `untrusted`, `admin.vm.property.Set+ip` assigned duplicate `ip=10.137.0.10` to `pr-minted-test` (`rc=0`). Because a child VM's `backup-restore-in-progress` tag permanently blocks startup and is **not** stripped by restore finalization on child VMs, **`dom0` manually deleted `backup-restore-in-progress`** before starting `pr-minted-test` (`rc=0`), overwriting `sys-firewall` QubesDB `/qubes-firewall/10.137.0.10/` from `0000 = action=drop` to `0000 = action=accept` while `dom0` `qvm-firewall personal list` still showed `0 drop`.

What it supports: [bounded restore observation](../verification/maintainer-triage/11317-bounded-restore-observation.md), [retracted QSB notice](../advisories/01-in-qubes-threat-model-qsb/03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md), and [WORKAROUNDS.md section 3](../advisories/WORKAROUNDS.md#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01).

## How to read trace 15 (`H09-01`)

Live Qubes OS 4.3.2 capture inside dedicated test qube `h10-lab` using a raw vchan observer (`vmtap.py`) while `dom0` runs `qubesdb-write -d h10-lab /qubesdb-leak-poc chain01`:

- Initial sync entries (`type=11`) show `postNUL+pad_nonzero=0/...` except the sync-end frame (`path=b''`, `12/65`).
- The replicated `WRITE` frame (`type=1`, `path=b'/qubesdb-leak-poc'`, `dlen=7`) shows `postNUL+pad_nonzero=29/48` non-zero `dom0` userspace ASLR/stack bytes in the 72-byte `struct qdb_hdr` forwarded verbatim over vchan (`[VMTAP] GOT_REPLICATION_FRAME`). These are `dom0` userspace bytes only, not kernel KASLR or kernel heap data.

What it supports: [QubesDB dom0 stack/ASLR leak advisory](../advisories/02-outside-threat-model-worth-fixing/18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md) and [`reproducers/H09-01-qubesdb-dom0-stack-leak/`](../reproducers/H09-01-qubesdb-dom0-stack-leak/).

## How to read trace 16 (`H03-01` to `H03-04`)

Deterministic Xvfb + ASan/UBSan + `-O2` + unit-test output matching installed live `dom0` `qubes-gui-daemon-4.3.18` (verified byte-identical in affected functions to `v4.3.19` and upstream `main` `9d1dc96`):

- **`H03-01`:** `override_redirect` 2 px colored border bypass: `[PRE-FIX ] red_border_pixels = 0 / 1264` -> `[POST-FIX] red_border_pixels = 1264 / 1264`.
- **`H03-02`:** Stale `_NET_FRAME_EXTENTS` panel overlap: `[PRE-FIX ] actual X11 position = (-2, 0)` -> `[POST-FIX] actual X11 position = (0, 28)` (workarea starts at `(0, 28)`).
- **`H03-03`:** Uninitialized `transient_for` in `process_xevent_mapnotify`: `[PRE-FIX ] wire transient_for = 0xdeadbeef`.
- **`H03-04`:** `MicDeviceExtension` trusting AudioVM `untrusted_qdb`: forged `device-list-attached:mic` count `1 -> 0` and `dom0` QubesDB `/audio-input-config/work` after unattached switch `b'1' -> b'0'`.

What it supports: [GUI border bypass advisory](../advisories/01-in-qubes-threat-model-qsb/02-HIGH-gui-daemon-override-redirect-border-bypass.md), [non-QSB GUI daemon advisory](../advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md), and [`reproducers/H03-01-to-04-gui-daemon-invariants/`](../reproducers/H03-01-to-04-gui-daemon-invariants/).

## How to read trace 17 (`H10-01` and `H10-02`)

Combines the decisive live `dom0` kprobe/ftrace capture with standalone ASan/UBSan pre-fix / post-fix verification:

- **Live `dom0` (`kernel-6.18.64-1.qubes.fc41.x86_64`, `h10-lab`):** Captures `1` `xenbus_dev_release` (`dev=0xffff888105cb1c50`, `xendev=dev-0x50=0xffff888105cb1c00`) followed by `2` matching `__unbind_from_irq` calls referencing the exact freed `xendev=0xffff888105cb1c00` on `dom0` local ports `582` (`0x246`) and `583` (`0x247`), with `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0` and `RECLAIMS_OF_FREED_ADDRESS=0` (bounded UAF only — no guest-to-dom0 RCE demonstrated).
- **ASan/UBSan `H10-01`:** Pre-fix aborts with `AddressSanitizer: heap-use-after-free` (`WRITE of size 4` in `unbind_from_irqhandler` -> `xen_blkif_disconnect` -> `xen_blkif_free`); `-DFIX_APPLIED` prints `PASS: FIX_APPLIED prevented all UAFs in both online=1 and online=0 paths.`
- **ASan/UBSan `H10-02`:** Pre-fix reports `M2P[17]=0xfffffffffffffffe` / `dom0 linux_pte=0x62`; `-DFIX_APPLIED` returns `rc=-22` and preserves `M2P=5` and `PTE=0x5063`.

What it supports: [third-pass folder 01](../advisories/01-in-qubes-threat-model-qsb/) (`H10-01`), [Xen 4.19.6 M2P race advisory](../advisories/02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md) (`H10-02`), [`reproducers/H09-01-H10-01-live-chain/`](../reproducers/H09-01-H10-01-live-chain/README.md), and [`reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/`](../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/).
- [`26-live-qubesdb-11322-pre-and-post-fix-vchan.txt`](26-live-qubesdb-11322-pre-and-post-fix-vchan.txt) — Live Qubes OS 4.3.2 (`xen-4.19.6-6`, `kernel-6.18.64-1.qubes`, `qubes-db-4.3.3-1.fc41`) before/after guest raw-vchan capture (`26/45` leaked `dom0` stack/padding bytes pre-fix -> `0/45` post-fix + normal sync self-test) for [#11322](https://github.com/QubesOS/qubes-issues/issues/11322).
- [`27-live-netback-m4-01-post-fix-10000-rounds.txt`](27-live-netback-m4-01-post-fix-10000-rounds.txt) — Live Qubes OS 4.3.2 (`xen-4.19.6-6`, `kernel-6.18.64-1.qubes`) post-fix 2-queue `xen-netback.ko` (`837ec9cb...`) verification in isolated `m401-test` -> `m502-test` (`queue 0 sent=10000`, `queue 1 sent=10000`, `finished rc=0`, unmodified `m401_monitor` `count=0`, `0` panics, `3/3` ICMP OK) for [#11328](https://github.com/QubesOS/qubes-issues/issues/11328).
- [`28-live-firewall-11318-11319-11320-11321-post-fix.txt`](28-live-firewall-11318-11319-11320-11321-post-fix.txt) — Live Qubes OS 4.3.2 (`xen-4.19.6-6`, `kernel-6.18.64-1.qubes`, `qubes-core-dom0-4.3.53`) post-fix verification for [#11318](https://github.com/QubesOS/qubes-issues/issues/11318) (named DispVM `0 drop` preserved across `qubesd` restart), [#11319](https://github.com/QubesOS/qubes-issues/issues/11319) (`expire=` rule auto-expired after `qubesd` restart), [#11320](https://github.com/QubesOS/qubes-issues/issues/11320) (`iifgroup 1` drop active), and [#11321](https://github.com/QubesOS/qubes-issues/issues/11321) (`dport=18080` & ICMP conntrack evicted, `delta=0` ping replies).
- [`29-live-gui-11316-11330ab-pre-and-post-fix.txt`](29-live-gui-11316-11330ab-pre-and-post-fix.txt) — Live Qubes OS 4.3.2 `dom0` X11 (`:0`) & guest `fedora-44-xfce` pre/post-fix verification for [#11316](https://github.com/QubesOS/qubes-issues/issues/11316) (`0/1264` -> `1264/1264` red border pixels on `override_redirect` `1x1` SHM popup) and [#11330](https://github.com/QubesOS/qubes-issues/issues/11330) (`qubes-guid` setuid `-p` cardinal validation & guest `qubes-gui` 50-atom `_NET_WM_STATE` preservation).
- [`30-live-qrexec-11331a-h02-pre-and-post-fix.txt`](30-live-qrexec-11331a-h02-pre-and-post-fix.txt) — Live Qubes OS 4.3.2 `dom0` pre/post-fix verification for [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) (`qrexec-daemon` 32-byte `service_params` VM↔VM/VM↔dom0 calls) and `H02` (`@dispvm:qrexec-dvm` source `deny` rule: bypass pre-fix -> `Request refused` post-fix).
- [`31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt`](31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt) — Live Qubes OS 4.3.2 `dom0` pre/post-fix verification for [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) (`tag-created-vm-with` protected-tag rejection, online duplicate-IP rejection, and real `86.4 MiB` `qvm-backup` -> `qvm-backup-restore --paranoid-mode` end-to-end) and [#11324](https://github.com/QubesOS/qubes-issues/issues/11324) (`../` icon traversal blocked while `_private.png` & `evince.png` generate).
- [`32-live-patched-xen-4196-and-kernel-61865-boot.txt`](32-live-patched-xen-4196-and-kernel-61865-boot.txt) — Isolated CoW Qubes OS 4.3.2 boot verification into patched `xen-4.19.6` (`build_id: 394319b3...`), patched `/usr/sbin/xenstored`, and patched `6.18.65-patched` `dom0`/VM kernel (`sys-net`, `sys-net-dm`, `sys-usb`, `sys-usb-dm`, `sys-firewall`, `sys-whonix` running).
- [`33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt`](33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt) — Live booted-hypervisor post-fix verification for [#11325](https://github.com/QubesOS/qubes-issues/issues/11325) & [#11327](https://github.com/QubesOS/qubes-issues/issues/11327) (`07`): `Trace 23` sequence executed from `dom0`, inside real `sys-usb-dm`, inside real `sys-net-dm`, and across alternate `get_info -> decrease` lifecycle orders (`PROBE_MAPPED=0`, zero stale P2M alias while `sys-net`/`sys-usb` stay healthy).
- [`34-live-kernel-11315-blkback-uaf-post-fix.txt`](34-live-kernel-11315-blkback-uaf-post-fix.txt) — Live booted-`dom0`-kernel post-fix kprobe/ftrace verification for [#11315](https://github.com/QubesOS/qubes-issues/issues/11315): 750 ms `dm-delay` VBD + 24-thread `O_DIRECT` + forced `XenbusStateUnknown` (`__unbind_from_irq` & `delayed_free_irq` complete before `xenbus_dev_release`, `W2_POINTER_MATCHES count=0`, normal `qvm-block` attach/detach PASS).
- [`35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt`](35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt) — Live booted-kernel verification for [#11329](https://github.com/QubesOS/qubes-issues/issues/11329) (guest `6.18.65-patched` `xen-blkfront` 16 MiB `O_DIRECT` & `xen-netfront` single/multi-page I/O) and [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) (PV `dom0` `/dev/xen/gntdev` `mremap` cleanly rejected with `EINVAL` keeping shared grant intact).
