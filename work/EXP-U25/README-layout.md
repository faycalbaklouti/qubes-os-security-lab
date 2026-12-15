# Lane directory layout

- `SUMMARY.md`: comparison tables for both setups, ranked findings, open items.
- `findings.json`, `covered-clean.md`.
- `finding-01/` upgrade and the LVM devices file: `report.md`, `poc/` (logs and scripts), `patch/` (qubes-dist-upgrade patch, build, test of the patched upgrade).
- `finding-02/` #7000 stale loop export: `report.md`, `poc/`, `patch/` (qubes-core-admin-linux patch, RPM build, before/after/regression).
- `finding-03/` Btrfs plus secondary LVM pool: `report.md`, `poc/`.
- `finding-04/` kernel-update blkid probing (tracker only): `report.md`, `poc/`.
- `finding-05/` upgraded RPM keyring (tracker only): `report.md`.
- `planned/`: draft public texts for the judges (nothing posted); `judge/`: the judge-queue manifests, also copied to `JUDGE-QUEUE/items/`.
- `raw/`: everything copied from aws4 `/srv/qubes-lab/runs/EXP-U25/` (logs, generated dom0 scripts, helper scripts, metadata images written by the test qubes, patches, RPMs, screenshots of the installs, ISO verification logs).

Log name prefixes: `A-` Btrfs lab u25b, `B-` upgraded lab u25u, `F-` fresh base-image lab u25f, `U2-` patched-upgrade lab u25u2. Logs of dom0 commands carry a `## where:` line with the lab dom0's boot_id and the UTC time; `*-boot*` and `*-reboot-unlock*` logs come from the host-side boot helper on aws4.
