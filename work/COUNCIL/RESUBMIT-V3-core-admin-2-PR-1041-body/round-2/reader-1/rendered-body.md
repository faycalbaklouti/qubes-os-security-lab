The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down.

I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations. The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.

The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.

I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md

[collapsed: Before: the installed qubes-core-dom0 4.4.1-1.96]

[collapsed: After: built from main fb2b66d8 with this commit]

[collapsed: Reverted: built from main fb2b66d8 without this commit]

[collapsed: Unit tests: main, new test only, fix applied and fix reverted]

[collapsed: Lint and the full suite on main and on this commit]

Fixes QubesOS/qubes-issues#11418

Written with AI assistance: AI models found the bug, wrote the patch, tests and this text, and ran them in a Qubes OS 4.4.1 virtual machine and a container, with no check by hand.
