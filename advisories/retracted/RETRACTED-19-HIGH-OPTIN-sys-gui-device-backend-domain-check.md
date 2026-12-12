# Retracted: `sys-gui` device-policy claims (#11323)

> **Moved on 12 December 2026** from `advisories/02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md` to this `retracted/` folder, so that the ranked advisory folders list only active reports. The text below is unchanged. See the [retracted pages index](README.md).

> **RETRACTED — no security impact demonstrated.** This filename retains its historical `HIGH` label only so links in the already-filed issue remain valid. Do not treat this page as an active advisory or apply a device-policy “fix” based on it.

On **2 December 2026**, Qubes OS maintainer `marmarek` [closed #11323 as not applicable](https://github.com/QubesOS/qubes-issues/issues/11323). The issue had reported a missing `backend_domain` authorization check (`H05A-04`) and an apparent bypass of `devices_denied` by auto-attachment (`H05A-03`). The maintainer explained why these do **not** cross the claimed security boundaries:

1. The supplied `sys-gui` setup intentionally delegates full administrative control (`admin-global-permissions: 'rwx'`). A restricted Interface qube should **not** be granted device-modification permissions; use a limited policy rather than relying on a second implicit backend check.
2. `devices_denied` guards against accidentally *manually* attaching a device in the UI. It is not a general deny policy for automatic assignments or API callers. Its narrower behavior is intentional.

The old unit tests identified these code paths but did not establish a vulnerability. No security impact was demonstrated. **Do not reopen this report without a new, independently verified trust boundary or user-visible correctness regression.**

**Important patch warning:** The historical [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) still includes changes to `H05A-03` and `H05A-04`. It must be **split before any upstream proposal**: remove the retracted device-policy changes, then independently test the unrelated firewall/restore changes it contains. A clean `git am` or an old passing test does not make its device changes appropriate.

This retraction does **not** cover `H05A-05` (`tag-created-vm-with` after paranoid restore), a separate claim assessed under [#11317](https://github.com/QubesOS/qubes-issues/issues/11317) and [its own advisory](RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** RETRACTED / working as intended upstream (`Class A2` Python device-extension logic: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: this retracted report concerned Python Admin API device-assignment validation (closed upstream as intended behavior, with no security impact demonstrated). Static Python AST verification (`py_ast_boundary_check.py`) confirms `0` native pointer writes, `0` `eval`/`exec`, and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

