# ben-grande review on #1041 (2026-12-15T17:02Z), verbatim from the snapshot; lines starting with ">" are his quotes of the live body

=====REVIEW ben-grande COMMENTED 2026-12-15T17:02:44Z
> The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down.
> 
> Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change.

Well, yes, it can call, and it would be able to call on the next boot also. 

> I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations. The test showed no Tor bypass, IP address leak or code execution.

> The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.

What I don't like is that this change is not deferred for the next boot is mostly usability, some policy denied popups will appear. So I am in favor for a fix in that direction, but I don't like the state of the current PR.

Making a Whonix qube a non-Whonix qube might have other unintended circumstances, I don't know if there is a use-case for that. There is a use case for making a Kicksecure into Whonix-Workstation. 

> The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.

The Whonix extension could have a `pre-set` that prevents deferred templates in case they change to a template which doesn't have `whonix-ws` feature.

If the qrexec policy supported evaluation of features and features based on active_template, that tag system could be avoided, but that would be a major change to the policy parsing.

@ArrayBolt3 @adrelanos Do you plan to support making a Whonix a non-Whonix?

> I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes.


---inline ben-grande qubes/vm/appvm.py None
We avoid writing things on `pre-set` because any other `pre-set` can try to block the property change. On the `vm.mix.net` case, there are certain checks made to prevent writing things unless necessary.

Although there are checks on `defer_template_change`, I'd rather avoid writing on `pre-set`.
---inline ben-grande qubes/vm/dispvm.py None
https://github.com/QubesOS/qubes-core-admin/pull/1041/changes#r4933002020
