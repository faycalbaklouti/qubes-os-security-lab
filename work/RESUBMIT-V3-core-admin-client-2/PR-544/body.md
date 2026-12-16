Starting a qube that uses a separate audio qube shows a "Denied" notification in dom0 each time, on Qubes OS 4.3. The audio qube runs qvm-start-daemon with only the audiovm service. When a watched HVM using it starts, sys-audio policy denies the daemon's admin.vm.feature.CheckWithTemplate+gui call on that HVM.

The old on_domain_spawn() check for another GUI qube required the guivm service, so audio-only qubes reached the GUI feature check. It now returns unless the guivm service is enabled, as on_domain_start() requires for GUI startup. A notify=no rule would hide the notification but still make the unnecessary call.

<details><summary><strong>Testing and verification</strong></summary>

I ran it on bare-metal Qubes OS 4.3.2 with an audio qube set up like qvm.sys-audio and an HVM qube using it. With stock python3-qubesadmin 4.3.36 in the audio qube, dom0 logged the CheckWithTemplate+gui denial once per start and showed the notification; with the fix installed, neither appeared, and in both runs the audio qube still started pacat-simple-vchan for the HVM. The new test_043 fails on main and passes with the fix, test_044 passes before and after, and pylint and run-tests only fail where main already does. I didn't test sys-audio with a real PCI sound card or a combined GUI and audio qube live. Logs, screenshots and the recording: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__544-rework/README.md

</details>

<details><summary>Before and after: dom0 qrexec policy log for one start of the HVM</summary>

Stock 4.3.36 in the audio qube:
```
qrexec: admin.vm.feature.CheckWithTemplate+audio: sys-audio -> test-hvm: allowed to dom0
qrexec: admin.vm.feature.CheckWithTemplate+audio-model: sys-audio -> test-hvm: allowed to dom0
qrexec: admin.vm.feature.CheckWithTemplate+gui: sys-audio -> test-hvm: denied: no matching rule found
```

4.3.36 with this fix:
```
qrexec: admin.vm.feature.CheckWithTemplate+audio: sys-audio -> test-hvm: allowed to dom0
qrexec: admin.vm.feature.CheckWithTemplate+audio-model: sys-audio -> test-hvm: allowed to dom0
```

The expected admin.vm.property.GetAll denials appear in both runs.

</details>

Related to QubesOS/qubes-issues#10534

Written with AI assistance: a user reported the problem and its cause, and AI models wrote the fix, the tests and this description and ran the tests on a Qubes OS 4.3.2 machine and in the CI container, with no step checked by hand.
