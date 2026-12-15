# Finding 02: review of the patch from a maintainer's point of view

Reviewer: lane EXP-U27-ver (did not write the original patch). Reviewed: EXP-U27's commit 3380dd27
(`Requires=qubes-firewall.service` in `vm-systemd/qubes-network.service`) against qubes-core-agent-linux
`main` 573c5c05, the open issues QubesOS/qubes-issues#2248 and #11352, and the closed #3269 and #7801.

## The finding itself

Confirmed (see the proof): when `qubes-firewall` is enabled but its start fails before it creates its
tables, `qubes-network` still enables forwarding and connected qubes send whatever their rules forbid.
It is not new: it is one case of the open issue #2248 ("firewall on-failure lockdown mode", `help wanted`),
which EXP-U27's duplicate check did not find.

## What the maintainers already decided

In #3269 (2017) marmarek set the intended behaviour:

> One may decide to not use qubes-firewall service at all [...] This means that not starting qubes-firewall
> should not lead to unusable network (in downstream VMs). But when started, indeed it should have safe
> fallback for cases like crash.

> What we can do now, as said earlier, is adjust qubes-firewall to block by default when the service is
> running (or crashed, but not intentionally stopped). And ensure it is started early enough - before
> enabling IP forwarding.

So three behaviours are intended: a qube that does not use the service forwards; a crash keeps blocking;
an intentional stop leaves the network usable. A failed start is the gap: the service is ordered before
forwarding, but forwarding does not wait for a successful start.

## Problems with `Requires=`

`Requires=` makes a failed start keep forwarding off, and it also changes two things the patch did not
need to change (both shown live in the proof, runs `f2-requires-*`):

1. `systemctl stop qubes-firewall` now also stops `qubes-network`, so forwarding goes off on an intentional
   stop, against the decision above; and `systemctl start qubes-firewall` does not bring it back, because
   `Requires=` only pulls in the required unit, not the other way round.
2. After one failed first start that the automatic restart recovers 5 s later, forwarding stays off until
   someone starts `qubes-network` by hand (EXP-U27 documented this as a trade-off).

On #11352 the reporter objected to exactly this effect when a similar change was offered there (12 Dec: it "will be
perceived by the user as network disruption"). Whonix-Gateway does use `Requires=whonix-firewall.service` in its own
network unit, so the alternative has a precedent; whether Qubes wants it is the maintainers' call.

## Revised patch (this lane)

Commit `network: keep forwarding off when qubes-firewall failed to start` (`ad4c56c4`) on `main` 573c5c05
(`finding-02/patch/`, 13 lines in two files):

- `vm-systemd/network-proxy-setup.sh` refuses to enable forwarding while `qubes-firewall.service` is `failed` or
  `activating` (the state during the wait for its automatic restart). The check runs only when `qubes-network`
  starts, so a later stop, restart, reload or crash of `qubes-firewall` behaves exactly as before.
- `vm-systemd/qubes-network.service` gets `Restart=on-failure` and `RestartSec=5s`, the same two lines
  `qubes-firewall.service` has, so forwarding comes up by itself once the firewall has started.

A service that is turned off (`qvm-service`), was never started or was stopped by hand is `inactive`, and
nothing changes for it. That follows marmarek's sentence in #3269: "not starting qubes-firewall should not lead
to unusable network", while a failure should "have safe fallback". Whonix-Gateway is not affected: its
`qubes-whonix-network.service` replaces `qubes-network.service` (`Alias=`) and runs its own script.
`shellcheck -e SC1117` (the CI invocation) is clean on the changed script (`logs/f2-final-branch.log`).

### A first, stricter variant that was dropped

The first rework (`13d6ecd4`, runs named `reviewed`) refused forwarding whenever the service was enabled for the
qube (`qsvc qubes-firewall`) but not active. It fixed the failure case just as well, but the live runs showed one
side effect: after `systemctl stop qubes-firewall` by hand, `systemctl restart qubes-network` failed and forwarding
stayed off until the firewall was started (`f2-reviewed-netrestart`), and a unit disabled inside the qube would
have stopped forwarding at boot. That contradicts the sentence quoted above, so the check was narrowed to the
failed states. Both variants and `Requires=` are compared in the proof (`alternatives.md`).

Design question left for the maintainer, noted in the planned PR text: whether they prefer the two-line
`Requires=` with its effect on an intentional stop.

## Bird's-eye checks of the reworked patch

- Callers. `network-proxy-setup.sh` is started only by `qubes-network.service`. The old SysV script
  `vm-init.d/qubes-core-netvm` calls `/usr/lib/qubes/init/network-proxy-setup`, a path that no longer exists, so
  no non-systemd caller is affected by the `systemctl` call.
- Ordering. `qubes-firewall.service` has `Before=qubes-network.service` and `Type=notify-reload`, so systemd runs
  the script only after the firewall's start job ended (READY or failure). On a healthy boot the unit is active
  by then (`f2-final-none`: forwarding up as early as with stock files). The same ordering holds for the
  retries (`f2-final-once`, journal in the proof).
- States. `systemctl is-active` prints the unit's active state; only `failed` and `activating` stop the script.
  `active`, `reloading`, `inactive` and `deactivating` pass.
- Retry cost. `RestartSec=5s` stays under systemd's default start limit (5 starts in 10 s), like
  `qubes-firewall.service`; the retries log a few lines every 5 s while the firewall is broken, next to the
  firewall's own traceback.
- systemd version. `Restart=on-failure` on a `Type=oneshot` unit needs systemd 244 or later; older versions
  refuse to load such a unit. The test template has 259; Debian 12, the oldest base among the templates of
  Qubes 4.3, has 252.
- Boot. Units ordered after `qubes-network.service` (`qubes-misc-post.service`, `network.target`) wait for the
  first start job only; the qube boots normally while the service keeps failing (`f2-final-always`).
- Stop order. Nothing changes at shutdown: `qubes-network` stops first (forwarding off), then `qubes-firewall`.
  In every run the shutdown of the firewall qube let no forbidden packet through (phase "shutting the firewall
  qube down" in each `phases.txt`).
- `qubes-network` started or restarted while `qubes-firewall` is stopped by hand behaves as before
  (`f2-final-netrestart`).
- `activating` at the moment the script runs can only mean the wait for an automatic restart: a start job of
  `qubes-firewall` that is still running holds the start of `qubes-network` back (`Before=`).
- Style. Both files keep their conventions (4-space indent, `>&2` message); `shellcheck -e SC1117` is clean.
  No test in the repository covers these two files; none was added.

## Live results

See the proof README: three arms (stock, changed files, stock again), the one-off failure, the must-keep-working
list, the `Requires=` comparison, and the network-restart case.

## Other designs considered

- `Requires=` (EXP-U27's patch): see above.
- `BindsTo=` plus `Upholds=` (EXP-U27's untested idea): forwarding would follow the firewall in both directions,
  which again turns an intentional stop into a network stop.
- Installing a drop table from the unit before the Python daemon starts (`ExecStartPre=`): fails closed even
  with a broken Python, but needs its own cleanup on an intentional stop and duplicates what the daemon's
  `init()` does. Larger than this problem needs.

## Not covered

- Package build and a Debian template (same two files).
- Start failures other than the injected one; the check looks only at the unit state.
