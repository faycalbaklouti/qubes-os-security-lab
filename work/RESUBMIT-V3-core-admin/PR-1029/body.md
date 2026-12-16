Untrusted software in an HVM without a Xen PV network driver, such as Windows without the Qubes Windows Tools network driver, keeps sending traffic through the old net qube after the user changes netvm while the HVM runs. `qvm-prefs`, `qvm-ls` and Qube Manager show the new value, so the user believes the qube is cut off, or routed through sys-whonix or a VPN qube, when it isn't. The issue's Linux reproducer showed this on Qubes OS 4.3.2. After `qvm-prefs <hvm> netvm <other>` exited 0, 19 of its packets in 20 s still arrived in the old net qube and none in the new one. With netvm set to none, they kept arriving too.

The stubdomain backs the emulated card with its own network interface, but a netvm change moves only the guest's interface. Until the toolstack moves the stubdomain's interface too, qubesd refuses a netvm change while the qube's stubdomain has a network interface. The error says to shut the qube down first. The Linux stubdomain removes its interface when the guest's PV drivers unplug the emulated card, so an HVM with PV network drivers can still switch while running.

The real fix belongs in libxl and the stubdomain.

A `default_netvm` change checks all qubes using the default before detaching any. A change or reset is refused if any affected HVM runs on the default net qube, and the error names that qube. For a paused HVM using its emulated card, qubesd now refuses the change immediately instead of waiting for resume (code review only, untested).

<details><summary><strong>Testing and verification</strong></summary>

I ran the issue's Linux HVM reproducer on nested Qubes OS 4.3.2 with the Linux stubdomain, not on real hardware. On signed `qubes-core-dom0` 4.3.55-1, tested before and after the patched package, both commands (to another net qube and to none) exited 0 and the HVM's packets kept arriving in the old net qube. With the patched `release4.3` package, both were refused with exit 1 and netvm stayed unchanged. PV, PVH and PV-driver HVM qubes still change net qubes while running, a refused `default_netvm` change leaves the other qubes connected, and the two new unit tests and CI's commands give each commit the same results as `main`. I didn't test a Windows guest or the MiniOS stubdomain, and the full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1029-r3/README.md.

</details>

<details><summary>Decisive lines</summary>

Signed 4.3.55-1:

```
### 19:40:23 qvm-prefs test-hvm netvm test-fwb
    exit code 0
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  19:40:55 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
```

With this change:

```
### 19:49:52 qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
```

</details>

Related to QubesOS/qubes-issues#6829

Written with AI assistance: users reported the bug, and AI models wrote the patch and this text and ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.
