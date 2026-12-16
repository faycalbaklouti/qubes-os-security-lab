The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down. The qrexec policy already uses the updated tags for calls from the old system.

Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations.

The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.

The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.

A later `pre-set` handler can still refuse the change after `active_template` has been set.

[collapsed: Testing and verification]

[collapsed: Before: the installed qubes-core-dom0 4.4.1-1.96]

[collapsed: After: built from main fb2b66d8 with this commit]

[collapsed: Unit tests and lint]

Fixes QubesOS/qubes-issues#11418

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.4.1 (development) in a virtual machine and in a container, with no check by hand.
