Applications in Whonix qubes can read dom0's timezone from QubesDB despite Whonix using UTC. This affects all Qubes-Whonix users with a non-UTC dom0. core-admin omits the entry when `anon-timezone` is set, but nothing sets it for Whonix.

The add-on now sets `anon-timezone` on Whonix-Gateway and Whonix-Workstation templates and StandaloneVMs. App qubes and disposables inherit it from their template. The add-on sets it on qube creation, load or template change, and when a new template sets `whonix-gw` or `whonix-ws`. Existing installs get it at the next qubesd start. Existing values take precedence, so `qvm-features <template> anon-timezone ''` opts out. Kicksecure qubes are skipped.

Switching to a non-Whonix template restores local time because the app qube inherits the setting rather than storing it. `qvm-features <app qube> anon-timezone` therefore prints nothing.

[collapsed: Testing and verification]

[collapsed: Before (stock 4.3.7)]

[collapsed: After (4.3.7 + this PR), qubes.PostInstall in the template, qubesd not restarted]

[collapsed: Lint on the PR head]

Fixes QubesOS/qubes-issues#11308

Written with AI assistance: AI models wrote the patch and this description and ran the tests in a Qubes OS 4.3.2 test VM, nothing was tested by hand, and the proof page lists the model for each step.
