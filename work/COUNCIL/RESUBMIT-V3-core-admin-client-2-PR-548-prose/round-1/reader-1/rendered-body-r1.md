`qvm-pci ls -s QUBE` shows PCI assignments for every qube. qvm-usb and qvm-block share the same qvm-device bug. list_devices() reads all assignments because a selected qube may provide devices to other qubes, but printed them all without filtering.

With qube names, `-s` now lists only devices assigned to or provided by a selected qube. Each row still lists all qubes assigned that device. Output is unchanged without `-s` or without qube names. `qvm-pci ls -s dom0` still lists every PCI assignment, because dom0 is their backend.

The filter reuses _load_devices() for the selected qubes. With the client cache enabled by qvm-device, this needs no extra Admin API call.

[collapsed: Testing and verification]

[collapsed: Before and after: qvm-pci ls -s work]

Fixes QubesOS/qubes-issues#9890

Written with AI assistance: a user reported the problem, and AI models wrote the fix, the test and this description and ran the tests in a Qubes OS 4.3.2 lab and in the CI container, with no step checked by hand.
