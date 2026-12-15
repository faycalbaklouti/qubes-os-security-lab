# Qube-side checks (second private lab, aws3 `u21`, dom0 boot_id d94b800e-17dc-4eae-9314-414d5f11b034)

Lab booted from `/srv/e2e/base/base-20261212.qcow2` at 01:17:05 UTC, dom0 ready after 76 s (01:18:24 UTC),
destroyed at 01:30:47 UTC. KSM on at L0.

Provenance of these files: the scripts wrote `vm-setup.log`, `vm-patched.log` and `vm-stock.log` in dom0, and
the same text (via `tee`) to `.out` files that were printed in full to the operator console when each run
ended. The final copy of the dom0 files failed silently and the lab was destroyed in the same step, so the
`.log` files here are transcriptions of that printed output, not copies of the dom0 files. Nothing was added
or removed except the duplicated first line of each run, which came from the launch command's `head -2`.
The scripts that produced them are in this directory and in `harnesses/lab/`.

| File | What |
|---|---|
| `vm-setup.log` | template clone `e2e-u21-tpl` upgraded from stock `4.3.15-1.fc44` to `4.3.15-1.fc44u21k1` (`rpm -Fvh`), four test qubes, test-only allow policy |
| `vm-patched.log` | patched pair `e2e-u21-a` -> `e2e-u21-b`: qvm-copy 3 MiB checksums match; `qrexec-client-vm` exits 10 s after the target is killed, status 255 |
| `vm-stock.log` | stock pair `e2e-u21-sa` -> `e2e-u21-sb`: qvm-copy 3 MiB checksums match; `qrexec-client-vm` still running about 3 minutes after the target was killed (S, `evtchn_read`) |
