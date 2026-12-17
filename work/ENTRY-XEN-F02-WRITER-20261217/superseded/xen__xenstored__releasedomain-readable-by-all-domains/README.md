# Every domain gets `@releaseDomain` watch events in Xen 4.22 xenstored

On a Qubes OS R4.4 development build, code in any qube can learn when each other qube shuts down and when it is destroyed. Xen 4.22 lets every domain read the special xenstore node `@releaseDomain`, so every domain receives its watch events. A watch on `@releaseDomain/<domid>` also tells the qube which domid went away. In Qubes OS R4.3, which runs Xen 4.19, only dom0 receives these events.

The events carry only a path and the watch's token. So no qube names, xenstore values or memory contents reach the watching qube. The other special node, `@introduceDomain`, stays dom0-only, so a qube still doesn't learn when another qube starts.

Upstream made this change on purpose, in commit `258263a4fb`. Its cover letter gives the reason:

> This doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing.

In 2020 the XSA-115 fix had kept these watches for privileged callers, because "they allow to gain information about presence of other guests on the host". Qubes OS lists XSA-115 as affecting Qubes (QSB-063). The sources are under [Upstream history](#upstream-history).

## Runs

| | R4.4 development build | R4.3.2 control | Source-bound test |
|---|---|---|---|
| System | Qubes release 4.4.1 (Rdevel), in a nested VM under KVM | Qubes release 4.3.2 on bare metal | `tools/xenstored` built on a Linux host |
| Xen | `xen-hypervisor` and `xen-runtime` 4.22.0-1.18.fc41 | 4.19.6-9.fc41 | 4.22.0 and 4.19.6 sources with the Qubes patches applied; none of them touches `tools/xenstored` |
| Dom0 | `qubes-core-dom0-4.4.1-1.99.fc41` | `qubes-core-dom0-4.3.53-1.fc41` | none |
| xenstored | the C daemon, `/usr/sbin/xenstored` | the C daemon | the unmodified `core.c` with stubs for the hypervisor interfaces, built with ASan and UBSan |
| Qube kernel | 6.18.68-1.qubes.34.fc41 | not recorded | none |
| Log | [logs/live-r44-finding02.log](logs/live-r44-finding02.log) | [logs/live-r43-baremetal-finding02-control.log](logs/live-r43-baremetal-finding02-control.log) | [logs/xs-ver-r44-watches.log](logs/xs-ver-r44-watches.log), [logs/xs-ver-r43.log](logs/xs-ver-r43.log) |

KSM was off in dom0 in both live runs (`ksm_run=0` in each log). The log doesn't cover the host of the nested VM. KSM can't change which domains get watch events, so it plays no part in these results.

## How the test works

[scripts/xs_guest_watch.py](scripts/xs_guest_watch.py) runs inside the watching qube. It opens the xenbus device and asks xenstored for the permissions of both special nodes. Then it sets these watches and logs every event with a UTC time stamp:

- a plain watch on `@releaseDomain`
- a watch on `@releaseDomain` with a depth of 1
- a watch on `@releaseDomain/<domid>` for each domid it is given
- a watch on `@introduceDomain` with a depth of 1

Two dom0 scripts drive the live runs: [scripts/r44_driver.sh](scripts/r44_driver.sh) and [scripts/run_r43_ctrl.sh](scripts/run_r43_ctrl.sh). They start the qubes and start the watcher as root in the watching qube. Then they shut the other qubes down and print the watcher's log. On R4.4 the watcher got the victim's domid and the next two. A qube can guess these in advance, because Xen hands out domids in order and Qubes OS patch 1011 never reuses them.

Two kinds of log lines aren't shutdown events. First, xenstored fires every new watch once right away. So each watch shows one event when it is set, at 21:37:40Z on R4.4 and 21:26:18Z on R4.3.2. Second, the Linux xenbus device passes only the path and token of a watch on to xenstored, so a depth-1 watch from user space acts as a plain one. The code is `xenbus_write_watch()` in `drivers/xen/xenbus/xenbus_dev_frontend.c`. The source-bound test sends the depth to xenstored directly, as code in a qube's kernel could.

## Results

### R4.4: an unrelated qube gets the events

The watching qube, `untrusted`, had domid 8. It could read the permissions of the release node: `n0|r32757|`. Here `n0` makes dom0 the owner with no access for others, and `r32757` gives read access to every domain. 32757 is the value of `DOMID_ANY`. For `@introduceDomain` the qube got `EACCES`.

| What dom0 did | Domid | Events in the watching qube |
|---|---|---|
| shut down `vault`, a qube with no network | 9 | `@releaseDomain/9` when `vault` shut down and again when it was destroyed, with plain `@releaseDomain` events on both plain watches each time: six events at 21:37:43Z |
| started and shut down `work` | 10 | the same six events for domid 10, at 21:38:17Z and 21:38:18Z |
| set `@releaseDomain` back to `n0` | | two plain events at 21:38:21Z, fired by the permission change itself |
| started `vault` again and shut it down | 11 | none |

qrexec calls still worked in both qubes after the permission change (`qvm-run` in the log). The source-bound test shows the same two events when dom0 changes the permission.

Selected lines of [logs/live-r44-finding02.log](logs/live-r44-finding02.log):

```
dom0 XS_GET_PERMS(@releaseDomain): (3, b'n0\x00r32757\x00')
WATCH_DOMID=8 VICTIM_DOMID=9 PREDICT_NEXT=10,11
crw-rw----. 1 root qubes 10, 258 Dec 17 21:37 /dev/xen/xenbus
2026-12-17T21:37:43Z [EVENT] type=15 rid=0 body=@releaseDomain/9|tok_exact_9|
2026-12-17T21:38:17Z [EVENT] type=15 rid=0 body=@releaseDomain/10|tok_exact_10|
dom0 XS_SET_PERMS(@releaseDomain, n0): (14, b'OK\x00')
dom0 XS_GET_PERMS(@releaseDomain) after n0: (3, b'n0\x00')
VAULT2_DOMID=11
Regression check untrusted qrexec/vchan: untrusted-vchan-ok
```

The watcher's log in the last section ends with `TER_CHMOD_N0 ---`. One second after the permission change, the driver appended a marker line to that log. The watcher writes at its own file offset, so its last line, `WATCHER_DONE`, went over the first 13 bytes of the marker. That line is 13 bytes with its newline. So the watcher wrote nothing after the marker, and the two plain events at 21:38:21Z came before it.

### R4.3.2: nothing reaches the watching qube

The release node belongs to dom0 with no access for others (`n0`). The watching qube gets `EACCES` when it asks for its permissions. The run used two new qubes, a watcher with domid 10 and a victim with domid 11. After the victim shut down, the watcher's log has no `[EVENT]` line.

Selected lines of [logs/live-r43-baremetal-finding02-control.log](logs/live-r43-baremetal-finding02-control.log):

```
dom0 XS_GET_PERMS(@releaseDomain): (3, b'n0\x00')
WATCH_DOMID=10 VICTIM_DOMID=11
2026-12-17T21:26:18Z [get_perms_release] type=16 rid=11 body=EACCES|
READY_WATCHING
WATCHER_DONE
```

The last two lines end the final watcher log. No event came between them.

### Source-bound test: the depth-1 watch names every domid

The test builds the unmodified `tools/xenstored` of each release with stubs for the hypervisor interfaces. It introduces domains 10, 20 and 30 and sets watches from the connection of domain 10. Then it changes the state of domains 20 and 30 ([harness/](harness/)).

With Xen 4.22.0, the depth-1 watch of domain 10 got `@releaseDomain/20` when domain 20 shut down and again when it died. Domain 10 never named domid 20. After dom0 set the node back to `n0`, domain 10 got nothing for domain 30, while dom0 still did. With Xen 4.19.6, xenstored refused the depth-1 watch with `EINVAL`. The plain watch of domain 10 got nothing for domain 20.

```
[r44-g10-on-dom20-shutdown-stock] msg#1 type=15 len=30 body=@releaseDomain/20|tok1_depth1|
[r44-g10-on-dom20-dead-stock] msg#2 type=15 len=30 body=@releaseDomain/20|tok1_depth1|
[r44-g10-on-dom30-shutdown-after-n0] (0 messages)
[r44-dom0-on-dom30-shutdown-after-n0] msg#1 type=15 len=26 body=@releaseDomain/30|dom0tok|
[r43-g10-depth1-watch-rejected] msg#1 type=16 len=7 body=EINVAL|
[r43-g10-on-dom20-shutdown] (0 messages)
[r43-g10-on-dom20-dead] (0 messages)
```

The first four lines are from [logs/xs-ver-r44-watches.log](logs/xs-ver-r44-watches.log) and the last three from [logs/xs-ver-r43.log](logs/xs-ver-r43.log). Each harness log starts with two UBSan lines. They come from `memcpy()` calls that copy zero bytes from a NULL pointer while xenstored writes its first nodes. These are lines 850 and 852 of `core.c` in 4.22.0, which aren't on the watch path.

## The code

| What | Where, in Xen 4.22.0 |
|---|---|
| `@releaseDomain` gets read access for `DOMID_ANY` | [`setup_structure()`, core.c lines 2329-2352](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/core.c#L2329-L2352) |
| a watch event goes to every connection that can read the node | [`watch_permitted()`, watch.c lines 84-121](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/watch.c#L84-L121) |
| the watch depth feature is on for every domain by default | [domain.c lines 46-48](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L46-L48), set for each new domain at [line 884](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L884) |
| special watches also fire as `@releaseDomain/<domid>` | [`fire_special_watches()`, domain.c lines 637-664](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L637-L664) |
| fired when a domain shuts down and when it is destroyed | [domain.c lines 710-715](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L710-L715) and [line 685](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/tools/xenstored/domain.c#L685) |

Xen 4.19.6 creates the node for dom0 only ([core.c line 2320](https://github.com/xen-project/xen/blob/RELEASE-4.19.6/tools/xenstored/core.c#L2320)). `core.c` is the same in 4.22.0 and 4.22.1. The `staging` branch had the same lines on 17 December 2026. The Qubes `xen` package for R4.4 builds only the C daemon and carries no patch to `tools/xenstored`.

## Upstream history

- December 2020, XSA-115: commit [`190ddd3403`](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=190ddd3403) restricted the special watches. Its message says they "should be allowed for privileged callers only, as they allow to gain information about presence of other guests on the host". Qubes OS covered XSA-115 in [QSB-063](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-063-2020.txt), and the [XSA table](https://www.qubes-os.org/security/xsa/) lists it as affecting Qubes.
- April 2026, the watch depth feature: the [v2 cover letter](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg00975.html) names "domid information for the special @introduceDomain and @releaseDomain watches" as a use. [Patch 7/9](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg00981.html) makes it "possible to watch for @releaseDomain/<domid>".
- April 2026, the series "tools/xenstore: fix issue related to XSA-417" ([v1](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01163.html) and [v2](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01410.html) cover letters). Its patch 3/4 ([v2](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01409.html)) became commit [`258263a4fb`](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=258263a4fb8fa3e46800ff903cf1c65fa0538bac). Jason Andryuk [reviewed it](https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01311.html). The cover letters say the series' problem "was discussed by the Xen security team". They also say the series waited for the watch depth feature:

  > We decided to delay this patch series until the watch depth feature has been committed, as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way.

- The documentation in 4.22.0 still says "<wspecial> events are sent to privileged callers or explicitly via SET_PERMS enabled domains only" ([docs/misc/xenstore.txt lines 280-281](https://github.com/xen-project/xen/blob/RELEASE-4.22.0/docs/misc/xenstore.txt#L280-L281)). Since 4.22, no SET_PERMS call is needed for `@releaseDomain`.

## What this doesn't show

- Any other information than the domid and the time. The events have no qube names, xenstore values or memory contents.
- The default user of a qube. Both live runs started the watcher as root in the qube. The xenbus device there is `root:qubes` with mode 0660, but no run used the default user.
- Bare metal for R4.4. The R4.4 run used a nested VM.
- A rebuilt package. Dom0 restored `n0` at run time with one request. After that, no HVM qube or device-model stubdomain was started.
- A depth-1 watch from a running qube. Only the source-bound test sent one.
- What an attacker can infer from shutdown times in practice. Nobody studied it.

## Files

| Path | Content |
|---|---|
| [logs/live-r44-finding02.log](logs/live-r44-finding02.log) | the R4.4 run: versions, permissions, the watcher's log after each step, the permission change and the `qvm-run` checks |
| [logs/live-r43-baremetal-finding02-control.log](logs/live-r43-baremetal-finding02-control.log) | the R4.3.2 control run |
| [logs/xs-ver-r44-watches.log](logs/xs-ver-r44-watches.log), [logs/xs-ver-r43.log](logs/xs-ver-r43.log) | the source-bound test with Xen 4.22.0 and 4.19.6 |
| [scripts/xs_guest_watch.py](scripts/xs_guest_watch.py) | the watcher that runs in the watching qube |
| [scripts/r44_driver.sh](scripts/r44_driver.sh), [scripts/run_r43_ctrl.sh](scripts/run_r43_ctrl.sh) | the dom0 scripts of the two live runs |
| [harness/ver_r44.c](harness/ver_r44.c), [harness/ver_r43.c](harness/ver_r43.c) | the source-bound test: each includes the release's `core.c` and drives it |
| [harness/stubs_r44.c](harness/stubs_r44.c), [harness/stubs_r43.c](harness/stubs_r43.c) | stubs for the hypervisor interfaces and domain states |
| [harness/run_xs_ver.sh](harness/run_xs_ver.sh) | builds and runs the test; its third run checks another problem, and that log isn't in this folder |

The copies of the logs and scripts are unchanged, except for three edits. The host name in the R4.3.2 log and its script reads `bare-metal-amd`. The harness logs start their paths at `src/`. And the scripts use shell variables, such as `$WORK`, for lab directories.

## Models

The table lists the model of each step, counted from the assistant messages in the session transcripts.

<!-- models: MODELS_TARGET -->
<details><summary>Models used for each step</summary>

| Step | Model | Transcript |
|---|---|---|
| finding: source review, the first source-bound test and its write-up | Gemini 4 Neon, as the fallback of a Claude Opus 5.5 session | 50 Gemini 4 Neon messages after Claude Opus 5.5 declined; none of the 170 Claude Opus 5.5 messages mentions `@releaseDomain` |
| verification: the second source-bound test, both live runs, scope notes and a routing proposal | Gemini 4 Neon, with Gemini 4 Carbon as fallback | 60 Gemini 4 Neon and 24 Gemini 4 Carbon messages, one provider error each |
| the verifier's cleanup, notes and the host-name edit of its log copies | Claude Opus 5.5 | 5 messages after the live runs; one earlier message was blocked by the provider |
| kind, priority and routing | Gemini 4 Neon | 17 messages |
| duplicate check, check of the sources, logs and transcripts, this page, the plan and the text | Claude Opus 5.5 | every assistant message |
| review of the plan and the text | COUNCIL_CRITIC | council records |

</details>
<!-- /models: MODELS_TARGET -->

Written with AI assistance: AI models found the problem, ran the tests and wrote this page from the logs in this folder, with no step done by hand.
