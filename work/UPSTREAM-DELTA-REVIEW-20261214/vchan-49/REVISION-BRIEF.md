# Revision brief: QubesOS/qubes-core-vchan-xen#49 after #48

Our PR #49 ("vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs [bug:low]", head 505731685e9f) no longer applies to main. Upstream merged QubesOS/qubes-core-vchan-xen#48 on 13 Dec (4a64dca06b52, 866285adb878), which reworks the same functions. The two changes fit together: #48 acts only where domctl works, which is dom0, and ours acts only where libxenctrl is not opened at start, which is everywhere else. The rebase is small, but it changes which code runs in both places, so the PR needs a new end-to-end proof before the push.

Revise #49 in place. Don't open a new PR, don't resend the kernel patches, and don't comment on #48.

## State on 14 Dec 2026

#49 has no review and no maintainer comment. GitHub shows it as conflicting. Its last pipeline was green.

On QubesOS/qubes-issues#9717 marmarek asked on 11 Dec to send the kernel part upstream, split in two. We answered on 12 Dec 07:08Z that both patches went to xen-devel on 11 Dec (Message-ID `179702185684.2145175.6463388890604751600@proton.me`) and that the library side is #49. At that time there were no replies.

During the review of #48 marmarek saw qrexec-daemons spinning and one daemon exiting early, and could not reproduce either later. He is watching this code for regressions in dom0. His last comment there says the build-time check for `@releaseDomain/<domid>` only makes sense for a dom0 build, and that giving the watch to a domU would need a guard on domctl access.

Our review of #48 from 4 Dec was called unreadable by its author, and marmarek agreed it was hard to read. Whatever text goes with this revision has to be short.

## Before touching the branch

Read the replies to the xen-devel thread first. lore.kernel.org is behind a bot check, so read them from the shared inbox through the running mail watcher (IMAP on port 1143). Don't start a second hydroxide. If a kernel maintainer asked for a different ioctl number or struct, the library follows that. If they rejected the ioctl, stop and write that down: the PR then becomes a draft or is withdrawn, and a judge decides which.

Read #49 and #9717 again, in full, right before the push. A maintainer's newer word wins over this brief.

## The design merge

Three ways to combine the two changes were considered.

Keep our dom0 test as the one switch. `libvchan__use_xc_at_init()` reads `/proc/xen/capabilities` and opens libxenctrl at start only in dom0. `libvchan__watch_peer_death()` returns at once when there is no handle. In dom0 nothing changes compared with #48. Everywhere else nothing opens privcmd unless the kernel lacks the ioctl. This costs one guard line and two changed call sites on top of the old PR. Its weak point: if dom0 can't read `/proc/xen/capabilities`, it silently loses #48's watch. The dom0 arm of the proof below catches that on a real system.

Keep upstream's domctl probe as the one switch. Open libxenctrl at start everywhere, probe, and close it again where the probe fails. This keeps "anywhere domctl works" exactly. It doesn't work for us: with restricted privcmd, opening and using privcmd is what makes a qube hang at boot (row 2 of the table in the PR body), and avoiding that is the point of #49.

Decide by trying the xenstore watch first. No dependence on `/proc`, but every VM process would open one more xenstore connection at start just to find out, and it reorders code that upstream merged a day ago.

Use the first. A candidate that does exactly this is in this directory.

## What the rebase has to get right

`vchan/init.c` merges by itself, and that is the trap. After the automatic merge `libvchan_server_init()` and `libvchan_client_init_async_finish()` call `libvchan__watch_peer_death(ctrl)` (`init.c:63,241` upstream) right after our conditional open. Outside dom0 `ctrl->xc_handle` is then NULL, and upstream's function hands it to the domctl probe (`io.c:110` upstream, which calls `xc_domain_getinfo_single()` at `io.c:45`). Without a guard every vchan user in every VM would pass NULL into libxenctrl at start. I read that as a crash; I did not run it. The candidate adds `!ctrl->xc_handle ||` in front of the probe.

The conflicts themselves, in `vchan/io.c` and `vchan/libvchan_private.h` (`rebase-conflict.diff`):

| Place | Keep from #48 | Keep from ours |
|---|---|---|
| top of `io.c` | `libvchan__domctl_alive()` unchanged | the ioctl block, `libvchan__use_xc_at_init()`, `get_xc_handle()` |
| `libvchan__check_domain_alive()` | the call to `libvchan__domctl_alive()` and the event channel fallback | the `ctrl` argument, the ioctl path when there is no handle, the lazy open |
| `libvchan__arm_death_watch()`, `libvchan__wait_event()` | everything | only the new argument of `libvchan__check_domain_alive()` |
| `libvchan_is_open()` | `if (ctrl->peer_dead) return VCHAN_DISCONNECTED;` | the ioctl path, the lazy open, `interdomain_status_to_state()` |
| `libvchan_close()` | closing the epoll fd and `death_xs` | closing `evtchn_fd` |
| `struct libvchan`, prototypes | the four death watch fields, `libvchan__watch_peer_death()` | `evtchn_fd`, `xc_open_tried`, `libvchan__use_xc_at_init()` |

The ioctl must keep using `libxenvchan_fd_for_select(ctrl->xenvchan)`, the real event channel fd. `libvchan_fd_for_select(ctrl)` is an epoll fd in dom0 now.

## The candidate in this directory

`candidate-rebase-on-866285a.patch` is our commit rebased on 866285adb878 with the resolution above (3 files, 179 insertions, 22 deletions). `resolved/` has the two resolved files. The commit is also on branch `udr-49-candidate` in the scratch clone `work/qubes-core-vchan-xen` of this lane dir. It is unsigned.

It was compiled, nothing more. In a Fedora 44 container with xencontrol 4.21.0 it builds with gcc 16.2.1 and clang 22.1.8 under the repository's `-Wall -Wextra -Werror`, also with `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH` and with `-fsanitize=address,undefined`, and `-DCONFIG_STUBDOM` passes a syntax check (`candidate-build.log`). Upstream 866285a builds the same way. It was not run on Xen.

Treat it as a starting point. Read it as the maintainer would before using it.

## Open points for the maintainer-view review

The dom0 test by `/proc/xen/capabilities` now also decides whether #48's watch is armed. Say so in the commit message, since it is the one place where our change can affect dom0.

`libvchan__check_domain_alive()` takes `ctrl` instead of the libxenctrl handle. #48 added two callers; both change by one argument.

`libvchan_is_open()` treats EPERM from `xc_evtchn_status()` as connected. In dom0 that can't happen, but check that it doesn't hide a real disconnect there.

The library exports one more private symbol, `libvchan__use_xc_at_init` (18 instead of 17 `libvchan_` symbols). The repository already exports its other `libvchan__` helpers the same way.

Keep the diff against the new main as small as it is. Don't touch #48's blocking paths. The ring-index gap described in `leads/qubes-core-vchan-xen-4a64dca06b52.md` is a separate matter and stays out of this PR.

## The new proof

The published proof (`proofs/QubesOS__qubes-core-vchan-xen__49/` in the tracker, lane `L3-e2e-ipc`, scripts `t49.sh` and `t49b.sh`, the two kernel patches) covers the old head. Reuse its method on the rebased head, built as a package the way it ships.

In qubes, repeat the six rows of the table in the PR body with the rebased library in a template clone: stock and rebased library, VM kernel with and without the ioctl module, privcmd restricted and unrestricted. For each: does the qube boot, which `/dev/xen` descriptors do qrexec-agent, qubesdb-daemon and qubes-gui hold, and how long a caller waits after its peer is killed. Add one check that is new: the agents hold no xenstore watch and no epoll fd from the death watch, since that code is now compiled into the library they load.

In dom0, which the old proof did not need: install the rebased library on a Qubes OS 4.3.2 host under the lock and swap-log rules, restart the daemons that load it, and repeat the checks from #48's own description. A qube killed while its qrexec-daemon is blocked on a full control vchan: daemon and `(null)` domain gone within a few seconds. Another qube dying does not disturb a blocked daemon. `qrexec-client -w 5` to a qube that never connects times out after 5 s. qvm-start, `qvm-run` with 50 MB each way and `qubes.WaitForSession` work. Add marmarek's two cases: after another qube shuts down no qrexec-daemon spins, and pausing and resuming a qube does not end its daemon.

Three arms, as the proof rules ask. Baseline is upstream 866285a without our commit: the qube with restricted privcmd does not boot, the dom0 checks pass. Then the rebased head. Then the rebased head with our commit reverted, which must behave like the baseline again. The agent that writes the final commit does not run the baseline.

The proof lists what must keep working and checks each item:

- dom0 to qube calls, and qube to qube calls with 3 MB of data in both roles
- `qubesdb-read` and the GUI agent
- a normal call after the killed peer was restarted
- shutdown of the test qubes
- the build for the stubdomain (`-DCONFIG_STUBDOM`) and against Xen 4.22 headers

Record versions (`rpm -q`, `uname -r`, `xl info`), the boot_id of every machine, and whether KSM was on. The waits are compared in whole seconds, so KSM does not matter here.

## The push and the text

Sign the commit with the key the judge queue uses (C639016166787AC6), author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, and push with `--force-with-lease` after reading the PR once more.

The lane writes the planned body to its lane dir and queues it for a judge; it doesn't edit the PR itself. The body changes in three places. The sentence "This has a small overlap with #48 in `vchan/io.c` and `libvchan_private.h`; I can rebase." becomes one sentence saying that #48's watch is unchanged in dom0 and that outside dom0 nothing opens privcmd. The tested paragraph, the table and the folded traces are replaced by the new runs, with the new permalink. The dom0 result gets one row or one sentence. No history of the rebase, no comment after the push unless a maintainer asked something.

The PR already says that no upstream kernel has the ioctl yet. A maintainer will most likely wait for the kernel side before merging. That is fine and needs no further text.

## Files here

- `REVISION-BRIEF.md`, this file
- `rebase-conflict.diff`, the conflict as git reports it for a cherry-pick of 5057316 onto 866285a
- `candidate-rebase-on-866285a.patch` and `candidate-rebase-on-866285a.diff`
- `resolved/io.c`, `resolved/libvchan_private.h`
- `candidate-build.log`
