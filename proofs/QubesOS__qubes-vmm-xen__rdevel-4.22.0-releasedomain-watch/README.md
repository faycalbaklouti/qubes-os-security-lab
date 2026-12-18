# Any qube can see when other qubes stop, on Qubes OS R4.4 development builds

On Qubes OS R4.4 development builds, a normal user in any qube can receive xenstore watch events showing when other qubes stop and their domain IDs (domids), including disposables. On Qubes OS R4.3 the same program gets nothing.

Upstream Xen 4.22 deliberately lets every domain read `@releaseDomain` and receive its watch events. Events carry only a path and the watch's token. They reveal domids and times, not qube names, xenstore values or memory contents. This page doesn't claim a security vulnerability. Whether R4.4 should keep the dom0-only permission of R4.3 is a design decision for the Qubes OS maintainers. See the [audit notes of 17 December 2026](../../docs/audits/entry-points-2026-12-17.md) for the other results.

## Result

| System | Permission of `@releaseDomain` | Events the watcher got when other qubes stopped |
|---|---|---|
| R4.3.2 with Xen 4.19.6-9 | `n0`: dom0 owns the node and other domains have no access, so the qube's read fails with `EACCES` | none |
| R4.4 with Xen 4.22.0-1.18, as installed | `n0 r32757`: read access for every domain | one or two for each qube that stopped, each naming its domid |
| The same R4.4 system after dom0 set `n0` at run time | `n0` | none for the qube that stopped, and qrexec still worked |

`r32757` grants read access to `DOMID_ANY` (32757).

### R4.4

The watcher ran as `user` in the qube `untrusted`, which had domid 10 ([logs/r44-live-run.log](logs/r44-live-run.log)). It set one exact watch for each domid from 1 to 60 except its own. Nothing told it the domid of any other qube.

```text
22:29:34.517Z uid=1000 own_domid=10
22:29:34.525Z GET_PERMS @releaseDomain: n0|r32757|
22:29:34.699Z WATCH @releaseDomain/<domid> for domids 1-60 except 10: 59 set, failed: none
22:30:19.209Z EVENT @releaseDomain/11|dom11|
22:30:19.283Z EVENT @releaseDomain/11|dom11|
22:31:02.463Z EVENT @releaseDomain/12|dom12|
22:31:02.544Z EVENT @releaseDomain/12|dom12|
22:31:09.339Z EVENT @releaseDomain/6|dom6|
```

| Domid | Qube | What dom0 did | Events naming the domid |
|---|---|---|---|
| 11 | `vault` | `qvm-shutdown --wait`, started at 22:30:15Z | two |
| 12 | `work` | `qvm-shutdown --wait`, started at 22:30:59Z | two |
| 6 | a disposable | one `qvm-run --dispvm` call, started at 22:31:07Z | one |

[logs/r44-dispvm-domid.txt](logs/r44-dispvm-domid.txt) shows the disposable as domid 6, before the run. Each stop also fired the plain watch on `@releaseDomain`. The watcher and dom0 use separate clocks.

Then dom0 set the permission to `n0` at 22:31:19Z. The plain watch fired once more at that moment (22:31:19.112Z in the watcher's log), because a permission change is a change of the node ([docs/misc/xenstore.txt lines 257-258](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/docs/misc/xenstore.txt#L257-L258)). After that, `vault` started again as domid 14, inside the watched range. It answered `qvm-run`, then shut down between 22:33:57Z and 22:34:02Z. The watcher got no further event until it stopped at 22:34:05Z.

```text
dom0 set-perms @releaseDomain n0: OK
vault domid=14 (inside the watch window: yes)
qrexec into untrusted: watcher-qube-ok
phase D shutdown starts 22:33:57.131Z
vault halted 22:34:02.627Z
events after phase D shutdown start (expect none):
```

### R4.3.2

The watcher had domid 415 and set 60 exact watches on domids 405 to 465 ([logs/r43-control.log](logs/r43-control.log)). When domid 416 shut down, the watcher got no event.

```text
dom0 get-perms @releaseDomain: n0
domids: watcher=415 victim=416 (the watcher is not told the victim's domid)
22:18:19.399Z GET_PERMS @releaseDomain: error EACCES|
22:18:19.405Z WATCH @releaseDomain/<domid> for domids 405-465 except 415: 60 set, failed: none
events after READY: 0
```

## How it works

Xen 4.22 creates `@releaseDomain` with read access for `DOMID_ANY` ([core.c lines 2329-2352](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/core.c#L2329-L2352)). Upstream commit [`258263a4fb`](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=258263a4fb8fa3e46800ff903cf1c65fa0538bac) added that. Xen 4.19.6 creates the node for dom0 only ([core.c line 2320](https://github.com/xen-project/xen/blob/RELEASE-4.19.6/tools/xenstored/core.c#L2320)). The Qubes `xen` package for R4.4 carries no patch to `tools/xenstored`.

xenstored sends a watch event to each connection that can read the node ([watch.c lines 84-121](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/watch.c#L84-L121)). It fires `@releaseDomain/<domid>` when it sees a domain shut down ([domain.c lines 710-715](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L710-L715)). It fires it again when the domain is destroyed ([line 685](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L685)). After its call, dom0 kills a disposable instead of shutting it down ([`DispVM.cleanup()`](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L1163-L1175)). That is probably why the disposable gave one event and the other qubes two.

The xenbus device in a qube passes only the path and the token of a new watch on to xenstored (`xenbus_write_watch()` in Linux's `drivers/xen/xenbus/xenbus_dev_frontend.c`). So a program in a qube can't ask for the depth form of the watch, which names every domid that stops. xenstored accepts a watch on `@releaseDomain/<domid>` for a domid that doesn't exist yet. And Qubes OS hands out domids in sequence and never reuses them (patch 1011 in qubes-vmm-xen). So a range of future domids covers the qubes that start later, up to the end of the range. xenstored allows 128 watches per domain by default ([domain.c line 97](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L97)), and the qube's own kernel holds some of them.

## What upstream says

The cover letter of the series that made the change, [[PATCH v2 0/4] tools/xenstore: fix issue related to XSA-417](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01410.html), gives the reason:

> In order to allow guests to know that a Xenstore entry permission might have gone stale, allow unprivileged guests to receive @releaseDomain watch events. This doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing.

It also says the series waited for the watch depth feature, "as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way". So upstream meant guests to learn which domid stopped. Creation events stay dom0-only: the watcher's read of `@introduceDomain` failed with `EACCES` on both releases.

In 2020 the XSA-115 fix restricted these watches to privileged callers, because "they allow to gain information about presence of other guests on the host" (commit [`190ddd3403`](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=190ddd3403)). Qubes OS shipped that fix in [QSB-063](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-063-2020.txt), which describes the data as "non-sensitive domain and device lifecycle events". Xen 4.22.0 still documents these events as restricted to privileged or SET_PERMS-enabled domains ([docs/misc/xenstore.txt lines 280-281](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/docs/misc/xenstore.txt#L280-L281)).

## Reproduce on an R4.4 development build

1. In dom0, get the domid of the watching qube, for example with `xl domid untrusted`.
2. Copy [scripts/xs_release_watch.py](scripts/xs_release_watch.py) into that qube and start it there as the normal user. Its arguments are the log file, the run time in seconds and the first and last domid to watch, for example `python3 xs_release_watch.py ~/xs.log 600 10 60` for a qube with domid 10.
3. In dom0, start and stop another qube: `qvm-start vault && qvm-shutdown --wait vault`.
4. In the watching qube, run `grep EVENT ~/xs.log`. It shows `@releaseDomain/<domid>` for the qube that stopped.
5. In dom0, read the permission with the helper [scripts/xs_dom0.py](scripts/xs_dom0.py): `python3 xs_dom0.py get-perms @releaseDomain`. It prints `n0 r32757` on R4.4 and `n0` on R4.3.

To undo a test with `n0`, reboot. Don't put the stock permission back with `xenstore-chmod @releaseDomain n0 r32757`: that crashes xenstored 4.22 ([logs/r44-restore-default-crash.log](logs/r44-restore-default-crash.log), from [scripts/r44_phaseE.sh](scripts/r44_phaseE.sh)). The crash is a separate bug that only dom0 root can trigger. It went to xen-devel on 11 December 2026 as an [RFC patch](https://lore.kernel.org/all/179702203767.2146074.10639093054612052308@proton.me/).

## Environment

| | R4.4 | R4.3 |
|---|---|---|
| Host | nested VM under KVM | bare metal |
| KSM in dom0 | off (`ksm_run=0`) | off (`ksm_run=0`) |
| Qubes OS | 4.4.1 (Rdevel), installed from the weekly devel ISO of 6 December 2026 | 4.3.2 |
| Xen packages | `xen-hypervisor` and `xen-runtime` 4.22.0-1.18.fc41, built from qubes-vmm-xen `9b0525d` and signed by the Qubes OS Devel Host Packages Signing Key ([logs/r44-packages.txt](logs/r44-packages.txt)) | `xen-hypervisor` and `xen-runtime` 4.19.6-9.fc41 |
| xenstored | the C daemon `/usr/sbin/xenstored`, unchanged according to `rpm -V` | the same |
| Watching qube | AppVM on `fedora-44-xfce`, kernel 6.18.68-1.qubes.34, no net qube | AppVM on `fedora-44-xfce`, kernel 6.18.66-2.qubes, no net qube |

KSM doesn't affect which domains receive watch events.

## What this doesn't show

- The depth form of the watch from a running qube. It needs code in the qube's kernel, and the statement about it rests on the source.
- A watcher that advances its range to follow more qubes.
- Bare metal for R4.4.
- A rebuilt package. dom0 changed the permission at run time.
- Other components after the change. Only qrexec into two qubes was checked, and no qube with a device-model stubdomain started after the change.
- What someone can infer from the times in practice.

## Files

| Path | Content |
|---|---|
| [logs/r44-live-run.log](logs/r44-live-run.log) | the whole R4.4 run, versions first |
| [logs/r44-packages.txt](logs/r44-packages.txt) | the signing keys and the head of the package changelog on the R4.4 dom0 |
| [logs/r44-dispvm-domid.txt](logs/r44-dispvm-domid.txt) | `xl list` before the run, with the disposable as domid 6 |
| [logs/r43-control.log](logs/r43-control.log) | the R4.3.2 run |
| [logs/r44-restore-default-crash.log][crash-log] | the `xenstore-chmod` crash |
| [scripts/xs_release_watch.py](scripts/xs_release_watch.py) | the watcher |
| [scripts/xs_dom0.py](scripts/xs_dom0.py) | the dom0 helper that reads and sets the permission over the xenstored socket |
| [scripts/r44_driver.sh](scripts/r44_driver.sh), [scripts/r43_control.sh](scripts/r43_control.sh) | the dom0 scripts of the two runs |
| [scripts/r44_phaseE.sh](scripts/r44_phaseE.sh) | the dom0 script of the crash |

The logs and scripts have two edits from the originals. In the R4.4 log, two lines that described our lab image are replaced by one shortened note. The crash log lost a trailing line with the exit code of our remote shell.

[crash-log]: logs/r44-restore-default-crash.log

## Models

Counts come from completed assistant messages in the session transcripts.

<!-- models: faycalbaklouti/qubes-os-security-lab -->
<details><summary>Models used for each step</summary>

| Step | Model | Transcript |
|---|---|---|
| finding: source review of xenstored and a first source-level test | Gemini 4 Neon, as the fallback of a session that started on Claude Opus 5.5 | 50 Gemini 4 Neon messages; none of the 170 Claude Opus 5.5 messages mentions `@releaseDomain` |
| first verification: a second source-level test and live runs, not used on this page | Gemini 4 Neon, with Gemini 4 Carbon as fallback | 60 Gemini 4 Neon and 24 Gemini 4 Carbon messages, one provider error each; 6 Claude Opus 5.5 messages for cleanup and notes, one of them blocked by the provider |
| kind, priority and routing proposal: `sec:low`, a mail to the Xen security team | Gemini 4 Neon | 17 messages |
| second verification: the runs on this page, the source checks and the kind `bug:low` | Claude Opus 5.5 | 66 messages |
| duplicate check, check of the sources, logs and transcripts, the plan and this page | Claude Opus 5.5 | every assistant message |
| review of the plan, then cuts and a reader test on this page | GPT 6.3 Astra | council records: one critique of the plan, two rounds of cuts and a reader test, and one more round with the audit notes of 17 December 2026 |

</details>
<!-- /models: faycalbaklouti/qubes-os-security-lab -->

Written with AI assistance: AI models found the behaviour, ran the tests and wrote this page from the logs in this folder, with no step done by hand.
