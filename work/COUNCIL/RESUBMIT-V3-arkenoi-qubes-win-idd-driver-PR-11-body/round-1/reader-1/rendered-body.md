A compromised management qube controls its qrexec calls. With the optional testbed policy installed in dom0, it can open a shell outside the testbed and obtain a screenshot of a dom0 window. On `main`, the management qube tagged an unrelated qube `win-idd-testbed` and opened a shell in it. `local.WinWindowShot` returned a PNG of a dom0 window. With this branch the tag call and the shell are refused, and the service returns nothing.

Either `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy` is required. Screenshots also require `dom0/15-install-window-screenshot-service.sh`. The packaged user RPM installs none of them. The screenshot part also needs a dom0 window whose title contains the name of a halted testbed qube.

Both policies let the management qube read and change the tags of any qube (`admin.vm.tag.*` to `@anyvm`). All grants on other qubes depend on tags, so tagging a qube extends every grant to it, including `qubes.VMShell`. If no window matches the requested qube by `_QUBES_VMNAME`, the service searches windows without that property for the qube's name in their titles. qubes-guid sets `_QUBES_VMNAME` on every window it creates for a qube, the stubdomain window of an HVM included, so the fallback can only match dom0's own windows.

 mgmt/10 loses its four `@anyvm` tag rules; its per-tag rules for the kit's three tags stay. dom0/12 allows Set and Remove only on `@tag:created-by-$DEV`, and List on that tag and on `win-idd-testbed`. Only dom0 can set or remove the `created-by-<dev-qube>` tag assigned to each qube the dev qube creates. Unrestricted tag names let new test qubes join without dom0 intervention and let `quick-upgrade.sh` tag its subject `win-idd-subject`.

dom0/15 now selects windows by `_QUBES_VMNAME` alone. Guests without a GUI agent use the stubdomain window, so they need no title fallback.

The management qube can still set arbitrary tags on those qubes, extending any other policy that trusts those tags to them. `local.WinFullScreen` (dom0/07) still returns the whole screen by design.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #10

Written with AI assistance: AI models found both bugs, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.
