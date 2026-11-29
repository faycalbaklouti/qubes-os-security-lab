# qubes-core-admin & qubes-core-admin-linux Security Patch Verification Evidence

- qubes-core-admin commit: dbaf566 (fix/security-hardening, base 525f223) -> qubes-core-admin.patch (M1-M4, L1-L3)
  - Pre-fix (main): 7/7 tests FAILED; Post-fix: 7/7 tests PASSED + bash -n qubes.ConnectTCP OK.
- qubes-core-admin-linux commit: 30276f8 (fix/security-hardening, base 27643ac) -> qubes-core-admin-linux.patch (M5, M6)
  - Pre-fix (main): 2/2 tests FAILED; Post-fix: 2/2 new + existing test_qube_connection.py PASSED + bash -n qubes-dom0-update OK.
