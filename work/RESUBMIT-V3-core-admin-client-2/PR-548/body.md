`qvm-pci ls -s QUBE` lists every qube's assignments instead of just QUBE's. The same happens with qvm-usb and qvm-block. Since 922bce8, list_devices() passes an empty qube list to include assignments where the selected qube is the backend. This loses the selection.

list_devices() again passes the selected qubes. _load_devices() still reads the assignments of all qubes. It keeps an assignment only when a selected qube holds it or is the backend of the device. A listed device still shows every qube it is assigned to.  

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I installed stock 4.3.36, then 4.3.36 with the fix cherry-picked, then stock again. One PCI device and one block device were assigned to two other halted qubes. For a qube with no assignments, both commands below printed other qubes' assignments on stock and nothing with the fix. Nine other listings printed the same output in all three installs: by each frontend, with two selected qubes, with -s dom0, with -s and no qube, and with plain ls. I had no USB devices, and on main (4.4) only the new test_007 covers this. It fails without the fix. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin-client__548-rework/README.md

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
