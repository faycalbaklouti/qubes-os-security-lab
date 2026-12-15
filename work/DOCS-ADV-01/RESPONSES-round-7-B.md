# Round 7, part B: answers (05-HIGH, 05-MEDIUM, 06-MEDIUM)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 21:10 to 22:30 UTC. GPT 6.3 Astra returned only its opening line and Gemini 4 Carbon timed out, so only Gemini 4 Neon's points are answered here.

## Blocking points

| # | Point | Outcome |
|---|---|---|
| 1 | 05-MEDIUM, step 1 and the cause section say that stock `qubesd` reloads `firewall.xml` and runs `Firewall.load()` when it starts. | Fixed in both places. Step 1: "The timer existed only in the memory of the old process. The new process reads `firewall.xml` only when something first uses the firewall of the qube, and that load doesn't schedule the expiration callback either." Cause section: "`Firewall.load()` ... runs when the new `qubesd` first uses the firewall of a qube, for example when the qube starts after a reboot or when `qvm-firewall` reads its rules." Source: qubes-core-admin `v4.3.53`, `qubes/vm/mix/net.py:780-783` (the `firewall` property creates `Firewall(self)` on first use), `qubes/firewall.py` (`Firewall.__init__` calls `load()`, which schedules nothing; only `save()` sets the timer) and `net.py:332-341` (`domain-start` calls `reload_firewall_for_vm()`). The sentence on patch 03 ("`vm.firewall` is loaded lazily") now agrees with both. |
| 2 | 06-MEDIUM, the `rpm -q` line checks only dom0 kernel packages, and "the dom0 kernel packages are what the net qubes boot". | Fixed. "By default a qube boots a VM kernel that dom0 provides, from the VM kernel packages installed in dom0." The command is now `rpm -q kernel-qubes-vm kernel-latest-qubes-vm kernel-612-qubes-vm`. The QSB-129 sentence now says "the Linux kernel packages of dom0, in these versions". Sources: QSB-129 ("Linux kernel packages, version 7.3.7-2, 6.18.66-2, 6.12.120-2"; "By default, qube kernels are provided by dom0"); the yum index of 21:27 UTC has all three VM kernel packages in those versions in security-testing. |

## Non-blocking points

- 06-MEDIUM, "This" after the inserted evidence sentence: the boundary sentence now follows the reachability sentence directly, and the evidence sentence comes after "That puts the defects inside the Qubes threat model."
- 05-MEDIUM lead, "showed it": now "A live test on Qubes OS 4.3.2 showed the expired rule staying active. It restarted `qubesd` while a 20-second rule was active."
- 05-HIGH, "Legacy PulseAudio in dom0 | Not covered by the second series": now "Not tested. All runs used PipeWire." Both bare-metal series and the container runs used `pipewire-pulseaudio-1.2.8-1.fc41` or `pipewire` 1.2.8 (the page's environment tables).
- 05-HIGH, the separate audio qube: added "The sound card is then usually assigned to that qube too, so its mixer is there as well." The sentence that neither precaution was tested in that setup stays.
- 05-HIGH, "the tray icon": now "the Devices widget", as in the lead.
- 05-HIGH, `#8887`: now [qubes-issues#8887](https://github.com/QubesOS/qubes-issues/issues/8887). The gui-daemon commit `9795a4e` ("Always block on vchan I/O by default") says "Fixes: QubesOS/qubes-issues#8887".
- 05-MEDIUM model line, bare "It": now "The ledger does not record which model did which step." Added: "The proof folder of the pull request names the models of the pull request and its tests."
- 06-MEDIUM, sentence-initial "Qubes": now "QSB-129 of 11 December 2026 fixes this race."
- Heavy subjects: 05-HIGH lead is now "A compromised qube can keep receiving audio ..." (the precondition sentence follows). 05-MEDIUM (and 04-HIGH, RETRACTED-03): "The proof covers this bug together with other bugs in the same Python code of dom0: in `qubesd`, ..., `qmemman` and the app icons."
- CHOICE: agreed.

## Facts updated since round 7 (new sources, 15 December 2026)

- 06-MEDIUM: current-testing now also has 7.3.9-1 and 6.12.122-1 (yum index, 21:27 UTC). kernel.org ChangeLog-7.3.9 and ChangeLog-6.12.122 contain "xen-netback: serialise multicast filter list updates across queues" (XSA-546) and "xen-netback: reset the hash configuration when the control ring goes away" (XSA-547). The update paragraph, the defect table and the XSA-547 paragraph say so.
