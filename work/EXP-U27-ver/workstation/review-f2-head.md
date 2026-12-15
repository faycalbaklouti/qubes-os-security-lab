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

The reporter of #11352 objected to exactly the first effect when it was offered there.

## Revised patch (this lane)

Commit `network: keep forwarding off while qubes-firewall is not running` on `main` 573c5c05
(`finding-02/patch/`, 12 lines in two files):

- `vm-systemd/network-proxy-setup.sh` refuses to enable forwarding while the `qubes-firewall` service is
  enabled (`qsvc qubes-firewall`, the helper the network scripts already use) but not active. The check runs
  only when `qubes-network` starts, so a later stop, restart, reload or crash of `qubes-firewall` behaves
  exactly as before.
- `vm-systemd/qubes-network.service` gets `Restart=on-failure` and `RestartSec=5s`, the same two lines
  `qubes-firewall.service` has, so forwarding comes up by itself once the firewall has started.

A qube with the service turned off is not affected (`qsvc` is false). Whonix-Gateway is not affected: its
`qubes-whonix-network.service` is an alias for `qubes-network.service` and runs its own script.
`shellcheck -e SC1117` (the CI invocation) is clean on the changed script.

Design question left for the maintainer, noted in the planned PR text: whether they prefer the two-line
`Requires=` with its effect on an intentional stop.
