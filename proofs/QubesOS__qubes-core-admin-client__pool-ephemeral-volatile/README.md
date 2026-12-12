# qubes-core-admin-client: `Pool.ephemeral_volatile` is `True` for every pool

`qubesadmin.storage.Pool.ephemeral_volatile` returns `bool(self.config['ephemeral_volatile'])`. The value
comes from `admin.pool.Info` as the string `'False'` or `'True'`, and `bool('False')` is `True`, so the
property says `True` for every pool. `Volume` in the same file already compares with `== 'True'`; the patch in
`patch/` does the same and adds a test.

| | stock `python3-qubesadmin-4.3.36-1` | patched |
|---|---|---|
| `vm-pool` (`ephemeral_volatile False` in `qvm-pool info`) | `Pool.ephemeral_volatile=True` | `False` |
| test pool created with `ephemeral_volatile=True` | `True` | `True` |
| after `qvm-pool set ... -o ephemeral_volatile=False` | `True` | `False` |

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

No code in the Qubes repositories reads this property today (`qvm-pool info` prints the raw config), so only
third-party scripts that use the Python API see the wrong value. No security impact.

Status: held in the tracker, no upstream PR for now (see the lane notes: the fix is correct but has no
in-tree consumer, and the maintainers asked for fewer, higher-value PRs).

Files: `bare-metal/f05-before-stock.log`, `bare-metal/f05-after-patched.log` (the patched run also checks that
`qvm-pool add/info/set/remove` behave the same), `unit/` (new test fails on unpatched `main` `9bd168a` with
`True is not False`; 30/30 in `qubesadmin.tests.storage` with the patch), `patch/`, `scripts/t05.py`.
