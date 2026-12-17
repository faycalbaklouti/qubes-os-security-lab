# Qubes OS R4.4: any qube can see when other qubes shut down

On Qubes OS R4.4, any qube can learn when each other qube shuts down, and which domain ID it had. A watch program needs no root: as the normal user it gets a xenstore watch event for every qube that stops, disposables included. The event arrives before dom0's own `qvm-shutdown --wait` returns. On Qubes OS R4.3 the same program gets nothing.

The cause is upstream Xen 4.22. Its xenstored makes the special `@releaseDomain` node readable by every domain, and it sends the watch events of that node to every domain that can read it. Upstream changed it on purpose. Only domain IDs and timing leak: no qube names, no xenstore values and no memory contents. This page doesn't claim a security vulnerability. Qubes OS may still want R4.4 to keep the dom0-only permission of R4.3, and that is a design decision for its maintainers.

## Result

| System | Permission of `@releaseDomain` | Events the watcher got when other qubes stopped |
|---|---|---|
| R4.3.2 with Xen 4.19.6-9 | `n0`, so the read from the qube fails with `EACCES` | none |
| R4.4 with Xen 4.22.0-1.18, as installed | `n0 r32757`, readable by every domain | one or more per stopped qube, each naming its domid |
| The same R4.4 system after dom0 set `n0` by hand | `n0` | none, and qrexec still worked |

`r32757` grants read access to `DOMID_ANY`, the domid value 32757 (0x7FF5).

These lines from `logs/r44-live-run.log` show the leak. The watcher ran as `user` in the qube `untrusted` (domid 10), and nothing told it the domid of any other qube:

```
22:29:34.517Z uid=1000 own_domid=10
22:29:34.525Z GET_PERMS @releaseDomain: n0|r32757|
22:29:34.699Z WATCH @releaseDomain/<domid> for domids 1-60 except 10: 59 set, failed: none
22:30:19.209Z EVENT @releaseDomain/11|dom11|
22:31:02.463Z EVENT @releaseDomain/12|dom12|
22:31:09.339Z EVENT @releaseDomain/6|dom6|
```

| Domid | Qube | What dom0 did before the event |
|---|---|---|
| 11 | `vault` | started `qvm-shutdown` at 22:30:15Z |
| 12 | `work` | started `qvm-shutdown` at 22:30:59Z |
| 6 | a disposable | ran one command in it with `qvm-run --dispvm` at 22:31:07Z, then destroyed it when the command finished |

The file `logs/r44-dispvm-domid.txt` shows the domid of the disposable. Each of these qubes gave a second event at destruction. The plain watch on the node fired each time too.

Then dom0 set the permission back to `n0` at 22:31:19Z. After that, `vault` started again as domid 14, inside the watched range. The qube answered `qvm-run` and shut down between 22:33:57Z and 22:34:02Z. From the permission change until the watcher stopped at 22:34:05Z, it got no event.

On R4.3.2 (`logs/r43-control.log`) the same watcher got `EACCES` for the permission read and set 60 watches. The victim qube, domid 416, shut down, and the watcher got no event.

## How it works

Xen 4.22 creates `@releaseDomain` with read access for all domains. Upstream commit `258263a4fb` added this to the setup code of xenstored (`tools/xenstored/core.c`). xenstored fires the node when a domain shuts down and again when Xen destroys the domain. Each event goes to every connection that can read the node, and since 4.22 that means every domain. Xen 4.19 keeps the node readable by dom0 only, as the fix for XSA-115 made it in 2020.

The Linux `/dev/xen/xenbus` device forwards only a path and a token for a new watch. So programs in a qube can't use the depth form of the watch, which reports every domid. They don't need it. xenstored accepts a watch on `@releaseDomain/<domid>` for a domid that doesn't exist yet. Qubes OS also hands out domids in sequence and never reuses them (patch 1011 in qubes-vmm-xen). So in this test, watching domids 1 to 60 covered every qube and disposable that started after the watcher, up to domid 60.

## What upstream says

Upstream explains the change in the cover letter of the series [tools/xenstore: fix issue related to XSA-417](https://www.mail-archive.com/xen-devel@lists.xenproject.org/msg209434.html):

> allow unprivileged guests to receive @releaseDomain watch events. This doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing.

The letter also explains why the series waited for the watch-depth feature:

> as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way.

So upstream wants guests to learn which domid stopped. Creation events stay dom0-only: the watcher's read of `@introduceDomain` failed with `EACCES` on both releases.

In 2020, XSA-115 restricted these watches to dom0, and Qubes OS shipped that fix in [QSB-063](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-063-2020.txt). That advisory describes the data as "non-sensitive domain and device lifecycle events".

## Reproduce on R4.4

1. Copy `scripts/xs_release_watch.py` into a qube and start it there as the normal user: `python3 xs_release_watch.py ~/xs.log 600 1 60`. The arguments are the log file, the run time in seconds and the first and last domid to watch.
2. In dom0, start and stop any other qube: `qvm-start vault && qvm-shutdown --wait vault`.
3. In the watching qube, run `grep EVENT ~/xs.log`. It shows `@releaseDomain/<domid>` for the qube that stopped.
4. In dom0, run `python3 scripts/xs_dom0.py get-perms @releaseDomain`. It prints `n0 r32757` on R4.4 and `n0` on R4.3.

To undo a test with `n0`, reboot. Setting the stock permission again with `xenstore-chmod` crashes xenstored 4.22, as `logs/r44-restore-default-crash.log` shows. That crash is a separate bug that only dom0 root can trigger.

## Environment

| | R4.4 | R4.3 |
|---|---|---|
| Host | nested VM under KVM, KSM off in dom0 | bare metal, KSM off in dom0 |
| Qubes OS | 4.4.1 (Rdevel), weekly devel ISO of 6 Dec 2026 | 4.3.2 |
| Xen packages | `xen-hypervisor` and `xen-runtime` 4.22.0-1.18.fc41, built from qubes-vmm-xen `9b0525d`, signed by the Qubes OS Devel Host Packages Signing Key | `xen-hypervisor` and `xen-runtime` 4.19.6-9.fc41 |
| xenstored | C daemon `/usr/sbin/xenstored`, sha256 `5b463f35...21dc`, unchanged according to `rpm -V` | C daemon `/usr/sbin/xenstored`, sha256 `63b43a9a...6f0b`, unchanged according to `rpm -V` |
| Watcher qube | AppVM on `fedora-44-xfce`, kernel 6.18.68-1.qubes.34, no net qube | AppVM on `fedora-44-xfce`, kernel 6.18.66-2.qubes, no net qube |

## What this doesn't show

I didn't run the depth form of the watch live, because it needs a kernel module in the qube. The source shows that it reports every domid without a range. The R4.4 system ran nested under KVM, not on bare metal. The result doesn't depend on timing. The state after the change is a runtime permission change in dom0, not a rebuilt package. Apart from qrexec into two qubes, I didn't check whether anything in R4.4 relies on qubes getting these events.

## Files

| File | Content |
|---|---|
| `logs/r44-live-run.log` | The whole R4.4 run, versions first. One line naming our lab image is shortened. |
| `logs/r44-packages.txt` | The signing keys and the package changelog head of the R4.4 dom0 |
| `logs/r44-dispvm-domid.txt` | `xl list` with the disposable `disp4877` as domid 6 |
| `logs/r43-control.log` | The R4.3.2 run, with lab names for the watcher and victim qubes |
| `logs/r44-restore-default-crash.log` | The `xenstore-chmod` crash |
| `scripts/` | The watcher, the dom0 helper and the two driver scripts as they ran |

## Models

Models used: Gemini 4 Neon found the behaviour in a source review of xenstored, as the refusal fallback of a session that started on Claude Opus 5.5. Gemini 4 Neon and Gemini 4 Carbon checked it first, with a test harness and earlier live runs. Claude Opus 5.5 checked it again, ran the live tests on this page and wrote it.

Written with AI assistance: the models above found the behaviour, ran every test on this page and wrote it, and nothing here was checked by hand.
