# C: device interrupt event channel is unbound right after setup

Verdict: the daemon-side fact is REAL (harness and source); the effect on a guest is UNPROVEN.
Upstream: `QubesOS/qubes-vhost-frontend` `xenbus` at `890f0694ddeff74a9ddf6790456b0d779dcddaee`; introduced by `5fd299ac5aee` ("Remove dead code").

## What was shown

`XenDevice::setup` binds the guest's `event-channel`, attaches an eventfd with `IOCTL_EVTCHN_EVENTFD`, and drops the `XenEventChannel` when it returns. `Drop` calls `IOCTL_EVTCHN_UNBIND`; dropping the handle closes `/dev/xen/evtchn`.

Ioctls on that handle during `add_device` (test `t1_device_event_channel_is_unbound_after_setup`):

```
evtchn#25 open
evtchn#25 BIND_INTERDOMAIN dom=11 remote=66 -> local=101166
evtchn#25 EVENTFD local=101166 eventfd=28
evtchn#25 UNBIND local=101166 -> 0
evtchn#25 close
```

Control: with the field put back (`harness/claim1-control-keep-xec.diff`, two lines) the trace ends after `EVENTFD`, so the test that asserts the unbind fails (`logs/claim1-control-keep-xec.log`).

## What was not shown

Whether interrupts stop reaching the guest. In mainline Linux both `IOCTL_EVTCHN_UNBIND` and closing the file close the port, but `IOCTL_EVTCHN_EVENTFD` is not in mainline and its kernel patch is not public. If the developer's kernel keeps the port alive for the eventfd, nothing breaks. The developer runs this code daily and would notice dead interrupts at once, which argues that either it works on that kernel or it will be fixed without us.

## Who is affected

No one outside the developer's test setup. Functional only; no attacker.

## Recommendation

DO_NOT_SEND as an issue. If kit A is ever sent, `optional-note.md` can go in as its last paragraph; otherwise drop it. Record it in the tracker as "daemon-side fact verified, effect unconfirmed, not reported".
