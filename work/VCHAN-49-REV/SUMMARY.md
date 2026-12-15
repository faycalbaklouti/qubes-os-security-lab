# VCHAN-49-REV: QubesOS/qubes-core-vchan-xen#49 revised on top of #48

Result: done. The revised commit applies on upstream main `866285adb878` (#48 merged), was proven end to end in dom0 and in qubes on a nested Qubes OS 4.3.2 lab with three builds (main, the branch, the branch reverted), and is queued for a judge as `JUDGE-QUEUE/items/VCHAN-49-revision.json` (kind `pr-revision`).

## Design choice

Our dom0 test stays the one switch, as the revision brief recommends. `libvchan__use_xc_at_init()` reads `/proc/xen/capabilities`, and only where it contains `control_d` (dom0) does libvchan open libxenctrl at init. So in dom0 everything #48 added works as merged: the `XEN_DOMINF_dying` check and the `@releaseDomain` watch. Outside dom0 domctl always failed, so #48's watch was never armed there; it is no longer attempted, and nothing opens `/dev/xen/privcmd` at start. Peer checks use `IOCTL_EVTCHN_STATUS` on the vchan's own event channel fd (connected: own port; waiting: probe port `~0U` in the peer domain, `ESRCH` means gone). On kernels without the ioctl (`ENOTTY`/`ENOSYS`) libxenctrl is opened lazily on the first check, and the ring flags are the last fallback when privcmd is unusable (`EPERM` from restricted privcmd).

The two alternatives in the brief were not taken. A domctl probe everywhere would open and use privcmd in every qube at start, which is what hangs a qube with restricted privcmd. Trying the xenstore watch first would add one xenstore connection per vchan user in every VM and reorder code upstream merged a day earlier.

The weak point is a dom0 that can't read `/proc/xen/capabilities`: it would silently lose #48's watch. The dom0 runs check exactly this: on the branch, qrexec-daemon, qubesdb-daemon and qubes-guid (which runs as `user`) all hold the epoll fd that #48's watch creates (io.c:220, created only after the domctl probe succeeds), the same as on main, and a blocked qrexec-daemon exits within 2 s when its qube is killed.

marmarek's newest comment on #48 (13 Dec 03:57 UTC) says the `XENCTRL_VERSION` build check only makes sense for dom0 builds and that giving a domU the watch would need a domctl guard. That agrees with this design: outside dom0 the watch is not attempted. Nothing in it asks for a change to #49.

## What changed against the candidate, and why

The code is the review lane's candidate (`079bfdbb9dbb`, identical to `candidate-rebase-on-866285a.diff`) with one comment changed. Final commit `aa5f0b995a500e71bbca8b0e97816d30bfe5c960`, tree `704a43ed811b252cc4f20a131aaf523795635ff2`, parent `866285adb878`, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no co-author trailer.

- `vchan/io.c`, the comment above `libvchan__use_xc_at_init()`: it now says dom0 keeps libxenctrl for the dying check "and the @releaseDomain watch". The candidate's comment predated #48.
- Commit message: the dom0 paragraph now says how dom0 is detected (`control_d` in `/proc/xen/capabilities`), that this decides whether #48's watch is armed, and that outside dom0 the watch was never set up because domctl fails. The brief asked for this, since it is the one place where the change can affect dom0.

A maintainer-view read found nothing else to change. The NULL-handle guard (`!ctrl->xc_handle ||` before the domctl probe in `libvchan__watch_peer_death()`) is in place, so the automatic merge of `vchan/init.c` no longer passes NULL into libxenctrl. Server init sets `evtchn_fd = -1`, so `libvchan_close()` never closes fd 0; the client's temporary evtchn fd is closed once connected, and on a failed `libvchan_client_init_async_finish()` by `libvchan_close()`, which the caller runs. #48's blocking paths are untouched apart from the new `ctrl` argument at its two call sites. `EPERM` from `xc_evtchn_status()` mapped to "connected" can't occur in dom0. The library exports one more private symbol, `libvchan__use_xc_at_init` (18 instead of 17 `libvchan_` symbols).

## Kernel side

The xen-devel thread holds only our own mails (RFC 0/2 Message-ID `179702185684.2145175.6463388890604751600@proton.me`, 1/2, 2/2, and the separate libxenvchan RFC), read from the shared inbox on 14 Dec at 06:05 UTC. Nobody replied, so the ioctl stays as sent (`'E'`, 8, `{unsigned dom, port, status}`). The test kernel's `xen-evtchn.ko` carries RFC 2/2 and the `evtchn.c` part of RFC 1/2; RFC 1/2's `events_base.c` part is in the core kernel and was not in the test kernel.

## Live re-read before queueing (14 Dec, about 12:00 UTC, GitHub API)

- #49: open, not a draft, head `505731685e9f`, no comments, no reviews, `mergeable_state: dirty`. CI on the old head: `continuous-integration/pullrequest` success (GitLab pipeline 3187760321), `code-signing` success, `maintainer-tag` pending.
- QubesOS/qubes-issues#9717: 13 comments, the last is ours (12 Dec 07:08 UTC, linking the xen-devel RFC and #49). No newer maintainer word.
- Upstream: `main` and `master` still at `866285adb878`; `release4.3` is at "version 4.2.8" without #48.

## Three-run results

Environment: Qubes OS 4.3.2 nested in KVM on aws3 (private lab VM), dom0 kernel 6.18.64-1.qubes.fc41, xen-4.19.6-7.fc41, one dom0 boot (`8c4341f8-ad21-4097-9129-f8a63e40e6ca`) and one KVM host boot (`b09c74d7-8e85-44e6-8f77-eae7f8c6831a`) for all runs. KSM: on on the KVM host (`ksm_run=1`, QEMU `mem-merge=on`), off in dom0. The libraries were built as RPMs (fc41 for dom0, fc44 for the template clones). Runs on 14 Dec: main 10:31-10:41 UTC, branch 10:41-10:57, reverted 10:57-11:09, stock dom0 package restored at 11:09 (`rpm -V` clean).

Qubes based on the test templates (raw logs: `proof-for-publish/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/raw/vm-base.log`, `vm-pr.log`, `vm-rev.log`):

| Row | Build | VM kernel, privcmd | Boots | Agents' privcmd fds | Caller after peer killed |
|---|---|---|---|---|---|
| 1 | main | stock, unrestricted | yes | 4 privcmd + 2 hypercall from start | exits after 10 s |
| 2 | main | with ioctl, restricted | no (qrexec not reachable in 150 s) | - | - |
| 3 | branch | with ioctl, restricted | yes | none | exits after 11 s |
| 4 | branch | stock, restricted | yes | opened at first check | still waiting at 60 s (known limit) |
| 5 | branch | stock, unrestricted | yes | opened at first check | exits after 11 s |
| 6 | branch | with ioctl, unrestricted | yes | none | exits after 10 s |
| 1 again | reverted | stock, unrestricted | yes | as row 1 | exits after 10 s |
| 2 again | reverted | with ioctl, restricted | no (qrexec not reachable in 150 s) | - | - |

The waiting-state check (`vchan-wait-test`) matches: -1 after 10 s everywhere except row 4 (still waiting at 25 s), and no privcmd fd at start on the branch. No agent held an epoll or xenbus fd in any qube.

dom0 (raw logs: `raw/dom0-base.log`, `dom0-pr.log`, `dom0-rev.log`): identical for the three builds. `/proc/xen/capabilities` is `control_d`; qrexec-daemon, qubesdb-daemon and qubes-guid each hold 1 epoll fd plus evtchn, gnt*, 2 hypercall and 4 privcmd fds; 0-1 CPU ticks in 9 s after another qube shut down; alive with 0 ticks while their qube was paused; `qrexec-client -w 5` exits 125 after 5 s; a blocked qrexec-daemon is undisturbed when another qube is killed; when its own qube is killed, qrexec-daemon, qubes-guid, qubesdb-daemon and the domain are gone by 1624 / 1735 / 1800 ms; `top` idle at the end.

Normal-use list, passed with all three builds: `qvm-run` 50 MB each way with matching sha256 and five calls into each test qube; qube-to-qube calls with 3 MB in both roles; `qvm-copy` between qubes with matching sha256; `qubesdb-read`; GUI windows from qubes in dom0 (9 full-screen captures, each checked by eye: dom0 terminal from `work` in all three builds, xterm from every test qube that booted); a normal call after the killed peer was restarted; shutdown and restart of qubes; no CPU spin or early exit of dom0 daemons. Build checks: gcc and clang `-Werror`, `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH`, ASan/UBSan, `-DCONFIG_STUBDOM` syntax check, Xen 4.22 headers, Debian 13.

The first run was restarted twice before the final one because of script errors (a trailing `&` broken by `qvm-run`, and a bare `wait` that also waited for the log's `tee`). The discarded logs agree with the final run as far as they got; they are in `evidence/lane-evidence-unscrubbed.tgz`, not in the proof folder.

## Untested scope

- Stubdomains (HVM qubes), a GUI domain (sys-gui) and qubes with network were not run.
- Nested in KVM, not real hardware (the earlier proof of the pre-#48 head ran on bare metal).
- Package freshness against current-testing was not re-checked (no network qube in the lab).
- The ASan/UBSan harness (10/10 on the branch) uses mocks and was never run against main; it is secondary.
- The baseline was run by this lane, not by a different agent as PROOF-RULES ask (the orchestrator asked for all three runs); the queue item asks the judge to rerun or spot-check it.
- The separate clarity judgement on the PR body (PROOF-RULES 5c) is left to the judge, since lanes can't start subagents.

## Deliverables (lane dir on aws)

- `qubes-core-vchan-xen-49-rebased.bundle` (sha256 `87d171a9...`; `fix/evtchn-status-peer-check-9717` = `aa5f0b9`, `upstream-main` = `866285a`) and `0001-vchan-use-IOCTL_EVTCHN_STATUS-for-peer-checks-in-VMs.patch`.
- `push.md`: publish, sign (tree must stay `704a43ed811b`), force-push with lease on `505731685e9f`, body edit.
- `pr-body.md`: the new PR body, 240 visible words with a 3-row table, four folds (before, after, reverted, build checks), 58,827 characters, `<TRACKER_SHA>` placeholders, `Written with AI assistance.` last. Qube names in the folds are mapped to role names; the mapping is in the proof README.
- `proof-for-publish/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/`: README, tested paragraph, traces, raw logs, 9 screenshots, scripts, kernel hunks, build method and logs (60 files). Lab VM name and job label in scripts and `raw/run-all.out` replaced by `LAB` and `pr49-test`.
- `evidence/lane-evidence-unscrubbed.tgz`: the original logs, discarded attempts, screenshots and the unmapped PR body inputs.
- Queue item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/VCHAN-49-revision.json`. No reply is planned on #49.

## Lab cleanup

The only VM this lane started, the private nested lab `qubes-v49r` on aws3, was powered off cleanly from its dom0 (`qvm-shutdown --all --wait`, `systemctl poweroff`) on 14 Dec around 12:08 UTC after the stock dom0 package had been restored (`rpm -V` clean). Its QEMU process exited, its serial proxy and ssh master exited with it, and its directory `/srv/e2e/v49r` (1.4 GB overlay, logs) was removed after the logs were copied into the lane dir. No standing lab or bare-metal host was used, and no build containers are left on aws2.
