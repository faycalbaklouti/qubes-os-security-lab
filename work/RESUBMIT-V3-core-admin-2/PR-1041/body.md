The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down. The qrexec policy already uses the updated tags for calls from the old system.

Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations.

The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.

The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.

A later `pre-set` handler can still refuse the change after `active_template` has been set.

<details><summary><strong>Testing and verification</strong></summary>

I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes.

I tested on Qubes OS 4.4.1 (development) under KVM, where `main` with this commit reverted matched the stock run line for line except for labels and timestamps. With the patch, a halted qube switches templates at once, switching back while running restores the default `active_template`, a running unnamed disposable refuses the switch, and a pending change survives a qubesd restart. I didn't test real hardware, a real Kicksecure template, GUI clients, or Qubes OS 4.3.

Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md

</details>

<details><summary>Before: the installed qubes-core-dom0 4.4.1-1.96</summary>

```
$ qvm-prefs anon-whonix template fedora-44-xfce
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T09:58:18+00:00
```

</details>

<details><summary>After: built from main fb2b66d8 with this commit</summary>

```
$ qvm-prefs anon-whonix template fedora-44-xfce
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
```

</details>

<details><summary>Unit tests and lint</summary>

```
$ ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py
main fb2b66d8:                            42 passed
main with only the test change:           2 failed, 40 passed
this commit:                              42 passed
this commit with the code files of main:  2 failed, 40 passed
```

The two failing tests are `TC_90_AppVM.test_003_template_change_running` and `TC_00_DispVM.test_007_template_change`. black, pylint and mypy pass on `main` and on this commit.

</details>

Fixes QubesOS/qubes-issues#11418

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.4.1 (development) in a virtual machine and in a container, with no check by hand.
