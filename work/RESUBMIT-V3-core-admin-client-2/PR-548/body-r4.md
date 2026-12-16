`qvm-pci ls -s QUBE` lists the device assignments of every qube, not only those of QUBE. The same happens with qvm-usb and qvm-block. Since 922bce8, list_devices() loads assignments with an empty qube list. That way a selected qube is still found when it is the backend of a device assigned to another qube, but the selection is lost.

With this change, list_devices() passes the selected qubes again. _load_devices() still reads the assignments of all qubes. It keeps an assignment only when a selected qube holds it or is the backend of the device. A listed device still shows every qube it is assigned to. Without -s, or with -s and no qube, the output is unchanged. `qvm-pci ls -s dom0` still lists every PCI assignment.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a Qubes OS 4.3.2 test system. I installed stock 4.3.36, then 4.3.36 with the fix cherry-picked, then stock again. One PCI device and one block device were assigned to two other halted qubes. On stock, `qvm-pci ls -s` and `qvm-block ls -s` for a qube with no assignments printed those assignments, and with the fix they printed nothing. Nine other listings printed the same output in all three installs: by each frontend, with two selected qubes, with -s dom0, with -s and no qube, and with plain ls. I had no USB devices, and on main (4.4) only the new test_007 covers this. It fails without the fix. Proof: PROOF_URL

</details>

<details><summary>Before and after: qvm-pci and qvm-block ls -s work</summary>

```
$ qvm-pci ls -s work
dom0:00_1f.3  0x8086:0x2930::p0c0500  *pci-test (required)   (stock)
(no output)                                                  (fix)
$ qvm-block ls -s work
dom0:loop8  :8  *blk-test (auto-attach)                      (stock)
(no output)                                                  (fix)
```

</details>

Fixes QubesOS/qubes-issues#9890

Written with AI assistance: a user reported the problem. AI models wrote the fix, the test and this description, and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.
