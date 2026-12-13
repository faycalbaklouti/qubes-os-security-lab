# Tracker-Only Proof: `QubesOS/qubes-core-qrexec` `AssumeYesForAskResolution` special target resolution

- **Disposition**: Tracker-only (`[bug:low]`, functional fail-closed code-analysis bug with no open user report, per `qubes-devel` steer).
- **Upstream base (`main`)**: `af105736920a03d5ad1baa4c0406c67578404d20` (`fix.patch` verified clean via `git apply --check`).
- **Environment**: Nested Qubes OS 4.3.2 lab (`KSM on at L0`; `hostname=dom0`, `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, shipped `/etc/qubes/policy.d/80-whonix.policy`).

## Summary of Results

| Check | Stock (`4.3.15-1.fc41`) | Patched `qrexec_policy_exec.py` (restored after test) | Raw Log |
|---|---|---|---|
| `qrexec-policy-exec --assume-yes-for-ask --just-evaluate anon-whonix @dispvm qubes.OpenInVM+` | `denied: target @dispvm is not a valid choice` (`EXIT=1`) | `EXIT=0` (allowed) | [before-stock-4.3.15-1.txt](before-stock-4.3.15-1.txt), [after-patched-4.3.15-1.txt](after-patched-4.3.15-1.txt) |
