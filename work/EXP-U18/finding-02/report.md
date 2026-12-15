# finding-02: `qubes.DetachPciDevice` with no driver bound (qubes-core-agent-linux)

U18-06. The service writes to `/sys/bus/pci/devices/$BDF/driver/unbind` unconditionally. When the device has no driver in the qube the write fails, the service exits 1 and qubesd aborts the whole live detach (`live/17`: `line 4: /sys/bus/pci/devices/0000:00:01.0/driver/unbind: No such file or directory`).

Fix `5338a895` (branch `fix/security-hardening` in `qubes-core-agent-linux/` here, `patch/`): `[ -e "/sys/bus/pci/devices/$BDF/driver" ] || exit 0`. `sh -n`, `bash -n`, shellcheck clean. Live: with an edited in-qube copy of the service the same detach returns 0 and the device is removed (`live/17`); the edit was discarded by the qube's restart (`edited service lines left after restart (0 = stock): 0`). Not built into a template package.

Only reachable once finding-01 is fixed (before that, live detach never gets this far for HVM and crashes later for PV). Input comes from dom0; no security relevance. tracker-only.
