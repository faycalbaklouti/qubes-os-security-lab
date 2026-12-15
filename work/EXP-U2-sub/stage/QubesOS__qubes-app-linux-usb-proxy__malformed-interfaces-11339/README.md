# qubes-app-linux-usb-proxy: a malformed `interfaces` value from a USB qube (qubes-issues#11339)

A USB backend qube that writes a non-hex value to `/qubes-usb-devices/<port>/interfaces` in QubesDB makes
`qvm-usb list` fail in dom0, and a qube with a USB assignment from that backend fails to start. This is
QubesOS/qubes-issues#11339. The patch in `patch/` makes the loader turn any value that is not six lower-case
hex digits into the "unknown interface" entry (`?******`), so listing and starting keep working.

| | stock `qubes-usb-proxy-dom0-4.3.6-1` | patched |
|---|---|---|
| `qvm-usb list` with `:zz0101:` | `Error: Failed to list 'usb' devices ...` | `e2e-u2v-usb:1-1  ?******: Manuf Serial1` |
| `qvm-start` of the qube with the assignment | `Error: Got empty response from qubesd`, qube `Halted` | exit 0, qube `Running` |
| journal | `Start failed: Invalid characters in interface encoding` | nothing new |
| well-formed `:030101:` (regression) | `Keyboard: Manuf Serial1`, start works | same |

Environment of the end-to-end runs: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel
6.18.66-2.qubes.fc41, KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0, recorded in every log header),
one dom0 boot (`boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9`) for every run. Stock packages:
`qubes-core-dom0-4.3.53-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`,
`qubes-core-admin-client-4.3.36-1.fc41` (signed by the Qubes release key `1c3d9b627f3fada4`, see
`bare-metal/swap-in.log`). Patched packages were built from the same release tags plus the patch in this
folder (release suffix `u2vusb`, `u2vcore`, `u2vcli`; build script and RPM checksums in `scripts/`). All
four patched packages were installed together in one swap (16:30:41 to 16:32:55 UTC) and the stock
packages were reinstalled afterwards (`bare-metal/swap-out.log`: `rpm -V` back to the pre-swap baseline,
qubesd active). Test qubes were throwaway `e2e-u2v-*` AppVMs (Fedora 44 template), removed afterwards.
The lab host name is replaced by "bare-metal host 2" in the logs.

Files:

- `bare-metal/f01-before-stock.log`, `bare-metal/f01-after-patched.log`: the end-to-end runs. Section 1 of each
  is the normal-use regression check (well-formed value, assignment, start). The two `Traceback` lines in the
  journal extract of both runs come from the failed `qubes.USBAttach` of the fake device (there is no real USB
  device behind the QubesDB entry); they appear with and without the patch.
- `unit/`: the new test fails on unpatched upstream `main` `4591e95` with `ProtocolError`, and
  `TC_30_USBProxy_core3` passes 16/16 with the patch.
- `patch/`: the patch for `main` (with the test) and the variant applied to tag `v4.3.6` for the RPM build.
  The changed function is the same on `main`, `release4.3` and `v4.3.6`.
- `traces.md`: the same runs as collapsed blocks, as pasted in the PR.

No security impact is claimed: the backend qube decides which interfaces it reports, so this is a denial of
service by a broken or compromised USB qube against qubes that hold an assignment from it, cleared by
restarting the USB qube.
