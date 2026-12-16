Untrusted software in an HVM whose guest has no Xen PV network driver, such as Windows without the Qubes Windows Tools network driver, keeps sending its traffic through the old net qube after the user changes the qube's netvm while it runs. `qvm-prefs`, `qvm-ls` and Qube Manager show the new value, so the user believes the qube is cut off, or routed through sys-whonix or a VPN qube, when it isn't. On Qubes OS 4.3.2 I showed this with the Linux reproducer from the issue. After `qvm-prefs <hvm> netvm <other>` exited 0, 19 of its packets in 20 s still arrived in the old net qube and none in the new one. With netvm set to none, they kept arriving too.

The stubdomain backs the emulated network card with a network interface of its own, and a netvm change moves only the guest's interface. Until the toolstack moves the stubdomain's interface too, qubesd refuses a netvm change while the qube's stubdomain has a network interface. The error says to shut the qube down first. The Linux stubdomain removes its interface when the guest's PV drivers unplug the emulated card, so an HVM with PV network drivers can still switch while running.

This is the stopgap andrewdavidwong suggested in https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171. The real fix belongs in libxl and the stubdomain. The check looks at the stubdomain's interface and not at `virt_mode`, because "checking for HVM virt_mode is not enough reason" (ben-grande, https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181). The interface is what tells the affected qubes apart from the others.

Two behaviour changes are worth knowing about. A `default_netvm` change now checks every qube that uses the default before it detaches any of them. So a change or reset is refused as long as one affected HVM runs on the default net qube, and the error names that qube. Also, a paused HVM on its emulated card is now refused at once, where before the change waited until it resumed. I read this from the code and didn't run it.

The first commit is the fix. The second adds its tests, one in each existing test class.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system with the Linux stubdomain, not on real hardware, and used the issue's Linux reproducer as the HVM. With the signed `qubes-core-dom0` 4.3.55-1, which I tested both before and after the patched package, both commands (to another net qube and to none) exited 0, and the HVM's packets kept arriving in the old net qube. With a package built from `release4.3` plus this change, both were refused with exit 1, and netvm stayed as it was. PV, PVH and PV-driver HVM qubes still change net qubes while running, a refused `default_netvm` change leaves the other qubes connected, and the two new unit tests and CI's commands give each commit the same results as `main`. I didn't test a Windows guest or the MiniOS stubdomain, and the full logs are at PROOF_URL.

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
