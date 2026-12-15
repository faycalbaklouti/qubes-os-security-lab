# finding-01: live `qvm-pci detach` (qubes-core-admin `qubes/ext/pci.py`)

Covers U18-01 (HVM silent no-op), U18-02 (PV wrong device), U18-03 (PV `options` crash, duplicate of tracker S5B-CA-02 detach part), U18-07 (error path), and the qubesd-side workaround for U18-05 (libvirt).

## What breaks
- HVM qube (default for sys-net, sys-usb): `qvm-pci detach` exits 0, the device stays; qubesd logs `Device 00_06.0 already detached` (`live/01`, `live/06`).
- PV qube with two NICs: detaching the second one unbinds the first one's driver in the qube (`e1000e 0000:00:00.0 eth0: removed PHC`), then the libvirt call fails with `UndefinedError: 'options' is undefined` (`live/08`, `live/10`).
- Not security: the device stays with the qube that already had it; libvirt refuses to start another qube with it (`PCI device 0000:00:06.0 is in use by driver xenlight, domain e2e-u18-pv`, `live/07`).

## Root cause
`on_device_pre_detached_pci()` (main lines 487-538) parses `xl pci-list <xid>`. For HVM qubes libxl lists nothing (stubdomain owns the backend, Xen commit 83aa53f11094); for PV qubes the `Vdev` column is libxl's unset `vdevfn` (`00.0` for every device). The detach render of `libvirt/devices/pci.xml` lacks `options` (template reads it since 402afa19, 2017).

## Fix (branch `fix/security-hardening` in `qubes-core-admin/` here; patches in `patch/`)
1. `09bb4407 pci: fix detaching a PCI device from a running qube`: read the in-qube BDF from xen-pciback's `vdev-N` (bytes from `xen.lowlevel.xs`), refuse with a `QubesException` when there is no record, pass `options={}`.
2. `7467b927 pci: give libvirt the PCI backend in the device XML`: `<driver name="xen"/>` in the template; without it libvirt keeps a live-detached device "in use" until `virtxend` restarts (`live/12`, `live/13`).
3. `b7d4973b pci: report a failed live detach as an error`: drop the stray `vm.log.exception` argument ("--- Logging error ---", `live/17`), raise `QubesException` with the reason (`live/18`).

## Tests
Unit (`live/09`, `live/15`, `live/15b`, `live/18`): each commit's new tests fail on the code before it and pass after; `devices_pci` 26/26 with all three; `qubesvm` has the same 9 environment failures as unchanged main. Live on 4.3.53 (`live/11`, `live/12`, `live/14`, `live/18`): HVM refused with a clear error, PV right NIC removed, restarts work without restarting `virtxend`, sys-net restart OK. `black -l 80` clean at every commit. The non-test parts apply to release4.3.

## Status
tracker-only (marmarek's steer: no user report). Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/726722c975db1a12f4fc6b6f802c355a75ac9a6c/proofs/QubesOS__qubes-core-admin__pci-live-detach/README.md. Commit messages and the proof README were written in this lane (anthropic/claude-opus-5-5); no separate clarity or priority judge has reviewed them, which is needed before any upstream use.
