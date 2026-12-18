# Priority question: QubesOS/qubes-issues#11378 (and its fix PR QubesOS/qubes-core-qrexec#262)

Please judge the kind and priority of this item skeptically, as a Qubes maintainer would. Facts and logs: `FACTS.md` in
this lane dir; live run on bare-metal Qubes OS 4.3.2, `qubes-core-qrexec-dom0` 4.3.15.

## The item

Title now: "qrexec refuses calls after a qube registers an argument for a service name containing '+' [bug:mid]".
Labels set by maintainers: `C: core`, `P: default`, `needs diagnosis`, `pr submitted`, `affects-4.3`. The fix PR #262 has the
same tag and is open with no review.

## Precondition

dom0 must have a `policy.RegisterArgument` rule with a wildcard argument, such as
`policy.RegisterArgument * backend @anyvm allow target=dom0` (or `* *`, or a legacy 4.0 policy file named
`policy.RegisterArgument`). Qubes allows no `policy.RegisterArgument` calls by default. Its documentation tells admins to add
a rule for one exact service (`policy.RegisterArgument +example.Perform ...`). marmarek replied on the issue on 18 Dec that
the wildcard rule "is really a bad idea, as it allows granting access to any service, include `qubes.VMShell` and similar".

The documented one-service rule doesn't trigger the bug. Under `policy.RegisterArgument +test.Service ...`, registering
`test.Service+x` gave `Request refused` and wrote nothing, and `qubes.GetDate` still worked (live, 18 Dec).

## What happens

With the wildcard rule, the trusted backend registers an argument for a name with `+` (`test.Service+x`). dom0 appends a line
the policy parser rejects. From then on, every qrexec call that needs the policy is refused (`Request refused`; daemon log:
`error loading policy ... service 'test.Service+x' contains invalid characters`), until an admin removes the line in dom0.
The run showed this for calls from the backend. No data leaks and no access is granted. The effect is that qrexec calls stop
working, and the log says which file and line is at fault.

## Who can cause it

Only the qube named in the wildcard rule, which that rule already trusts to register arguments for any service. That trust is
already the larger problem marmarek points at.

## Proposed tag

`[bug:low]`. It needs a non-default rule that the docs don't suggest and the maintainer calls unsafe in itself. Only the qube
that rule already trusts can trigger it, and it's a visible lockout that removing one line in dom0 fixes.

Kind stays `bug`: nobody crosses a boundary they weren't already given, so there are no security grounds.

Notes for the judge:
- The issue went in through the default template (`P: default`). `P: minor` would match `:low`, but labels are the
  maintainers' call. A title-only edit wouldn't touch the body text marmarek quoted.
- PR #262 should carry the same tag as the issue.
