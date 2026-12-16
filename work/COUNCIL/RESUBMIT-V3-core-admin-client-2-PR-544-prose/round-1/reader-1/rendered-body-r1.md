Starting a qube that uses a separate audio qube shows a "Denied" notification in dom0 each time, on Qubes OS 4.3. The audio qube runs qvm-start-daemon with only the audiovm service. When a watched HVM using it starts, sys-audio policy denies the daemon's admin.vm.feature.CheckWithTemplate+gui call on that HVM.

The old on_domain_spawn() check for another GUI qube required the guivm service, so audio-only qubes reached the GUI feature check. It now returns unless the guivm service is enabled, as on_domain_start() requires for GUI startup.  A notify=no rule would hide the notification but still make the unnecessary call.

[collapsed: Testing and verification]

[collapsed: Before and after: dom0 qrexec policy log for one start of the HVM]

Related to QubesOS/qubes-issues#10534

Written with AI assistance: a user reported the problem and its cause, and AI models wrote the fix, the tests and this description and ran the tests on a Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.
