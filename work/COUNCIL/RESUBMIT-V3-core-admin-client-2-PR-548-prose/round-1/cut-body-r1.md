`qvm-pci ls -s QUBE` shows PCI assignments for every qube. qvm-usb and qvm-block share the same qvm-device bug. list_devices() reads all assignments because a selected qube may provide devices to other qubes, but printed them all without filtering.

With qube names, `-s` now lists only devices assigned to or provided by a selected qube. Each row still lists all qubes assigned that device. Output is unchanged without `-s` or without qube names. `qvm-pci ls -s dom0` still lists every PCI assignment, because dom0 is their backend.

The filter reuses _load_devices() for the selected qubes. With the client cache enabled by qvm-device, this needs no extra Admin API call.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2, stock core-admin-client 4.3.36 against 4.3.36 with the fix, both installed as RPMs; list_devices() is identical on main and v4.3.36. With a PCI device assigned to one throwaway qube and a block device to another, `qvm-pci ls -s work` and `qvm-block ls -s work` printed those assignments on stock and nothing with the fix. Listing by the frontend or the backend qube, `-s` without a qube, and plain `ls` printed the same before and after. The new test fails on main and passes with the fix; pylint and the existing tests are unchanged. No USB device was available. I ran only unit tests on main.

Full logs: PROOF_URL

</details>

<details><summary>Before and after: qvm-pci ls -s work</summary>

A PCI device is assigned to the qube pci-test, nothing to work.

4.3.36:
```
$ qvm-pci ls -s work
dom0:00_1f.3  0x8086:0x2930::p0c0500  *pci-test (required)
```

4.3.36 with this fix: no output.

</details>

Fixes QubesOS/qubes-issues#9890

Written with AI assistance: a user reported the problem, and AI models wrote the fix, the test and this description and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.
