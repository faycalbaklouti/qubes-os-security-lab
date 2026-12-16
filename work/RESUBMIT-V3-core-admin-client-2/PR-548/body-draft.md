`qvm-pci ls -s QUBE` lists the device assignments of every qube, not only those of QUBE. qvm-usb and qvm-block do the same, since all three are qvm-device. list_devices() reads the assignments of all qubes on purpose, because a selected qube can be the backend of a device assigned to another qube, but then it printed all of them without filtering.

With this change, `-s` with qube names keeps only the devices assigned to a selected qube or provided by one. A kept row still shows every qube the device is assigned to, as before. Without `-s`, or with `-s` and no qube, the output is unchanged. `qvm-pci ls -s dom0` still lists every PCI assignment, because dom0 is their backend.

The filter reuses _load_devices() for the selected qubes. qvm-device enables the client cache, so this re-reads the cached assignments and makes no new Admin API call.

Fixes QubesOS/qubes-issues#9890

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2, stock core-admin-client 4.3.36 against 4.3.36 with the fix, both installed as RPMs; list_devices() is identical on main and v4.3.36. With a PCI device assigned to one throwaway qube and a block device to another, `qvm-pci ls -s work` and `qvm-block ls -s work` printed those assignments on stock and nothing with the fix. Listing by the frontend or the backend qube, `-s` without a qube, and plain `ls` printed the same before and after. The new test fails on main and passes with the fix; pylint and the existing tests are unchanged. I had no USB device in the lab, and I tested main only with the unit tests.

Full logs: PROOF_URL

</details>
