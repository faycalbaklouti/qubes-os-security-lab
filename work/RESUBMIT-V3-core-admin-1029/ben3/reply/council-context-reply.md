# Context for the reply round (top-level comment on QubesOS/qubes-core-admin#1044, posted after the revision push)

## The comment it answers, verbatim (ben-grande, 2026-12-17T21:15:25Z)

```
> Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached

Ok, I don't like how it was and neither how it is now. It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can break the loop also.
```

## Facts the reply may use (fact sheet)

# Facts for the reply to ben-grande on QubesOS/qubes-core-admin#1044 (top-level comment)

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5. The reply is posted after
the revision is pushed.

## What it answers, verbatim (ben-grande, #1044 comment 7821201640, 17 Dec 21:15 UTC)

> > Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached
>
> Ok, I don't like how it was and neither how it is now. It also doesn't fix the original issue:
> https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can
> break the loop also.

## The answer (first sentence must say it)

1. The default_netvm change no longer stops at the first qube that fails: a new first commit catches the error for
   each qube in the loop that applies the new default (`on_property_set_default_netvm()` in qubes/app.py), logs
   it on that qube's log and goes on with the other qubes, the way `on_domain_started_net()` already handles an
   attach error when a net qube starts. The Admin API call then returns, so the new default is saved.
2. So a failed detach for one qube no longer keeps the qubes after it on the old net qube.

## What stays as before (one or two sentences)

3. The qube whose detach failed can keep its old interface, also when the new default is none, and reapplying
   the same default doesn't retry the detach. That's why the PR stays a draft.

## The question (direct, one sentence)

4. Should a failed detach also block that qube's traffic through the old net qube, or is the warning in its log
   enough? (Nothing in qubesd does such blocking today.)

## Leave out

Test results and the recovery procedure (they are in the PR's Testing section and on the proof page), #1029,
#1042, libxl, lane or host names, our earlier replies.

## Disclosure, exactly (last line)

Written with AI assistance (change, tests and live runs by Claude Opus 5.5, reviewed by GPT 6.3 Astra; reply drafted by WRITER_MODEL and trimmed by GPT 6.3 Astra).


## Live evidence behind the first paragraph (bare-metal Qubes OS 4.3.2, run G, revision arm, verbatim lines)

```
### 22:26:23 revision failing change: qubes-prefs default_netvm e2e-r1044t-netb
  exit code 0
  j WARNING: vm.e2e-r1044t-q2: Cannot update network
  j libvirt.libvirtError: An error occurred, but the cause is unknown
--- revision after 22:26:25
default_netvm in qubesd: [- e2e-r1044t-netb]; in qubes.xml: [<property name="default_netvm">e2e-r1044t-netb</property>]
  e2e-r1044t-q1: netvm=[D e2e-r1044t-netb] vifs=[backend=1213 state=4 ]
  e2e-r1044t-q2: netvm=[D e2e-r1044t-netb] vifs=[] libvirt-interfaces=1
  e2e-r1044t-q3: netvm=[D e2e-r1044t-netb] vifs=[backend=1213 state=4 ]
```

On the posted head (draft arm) the same command exits 1, q3 keeps its vif on the old net qube (backend 1212) while its netvm shows netb, and qubes.xml keeps neta.
