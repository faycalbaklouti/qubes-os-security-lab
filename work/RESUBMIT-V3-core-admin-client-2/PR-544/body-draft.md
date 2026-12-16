In a qube that runs qvm-start-daemon with only the audiovm service, such as sys-audio from the qvm.sys-audio formula, every start of a watched HVM qube that uses it makes the daemon call admin.vm.feature.CheckWithTemplate+gui on that qube. The sys-audio policy denies the call, so dom0 logs the denial and Qubes OS 4.3 shows a "Denied" notification each time.

on_domain_spawn() returned early only when the guivm service was enabled and the qube's guivm was another qube, so an audio-only qube fell through to the GUI feature check. It now returns when the guivm service is not enabled, the same service on_domain_start() requires before it starts a GUI daemon. With the guivm service enabled nothing changes. I chose this over a notify=no policy rule because that would hide the notification and keep the useless call.

Related to QubesOS/qubes-issues#10534

<details><summary><strong>Testing and verification</strong></summary>

I ran it on bare-metal Qubes OS 4.3.2 with an audio qube set up like qvm.sys-audio and an HVM qube using it. With stock python3-qubesadmin 4.3.36 in the audio qube, dom0 logged the CheckWithTemplate+gui denial once per start and showed the notification; with the fix installed, neither appeared, and in both runs the audio qube still started pacat-simple-vchan for the HVM. The new test_043 fails on main and passes with the fix, test_044 passes before and after, and pylint and run-tests only fail where main already does. I did not test a sys-audio with a real PCI sound card, nor a combined GUI and audio qube live. Logs, screenshots and the recording: PROOF_URL

</details>
