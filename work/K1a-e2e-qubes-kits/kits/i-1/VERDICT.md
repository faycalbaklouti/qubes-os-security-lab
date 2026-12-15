# i-1 QubesOS/qubes-app-yubikey: READY

- Upstream: `da8f9e368261c7e34e1cfd27ac048c34ca82aaaa` (1.3.1). Patch: `patch/0001-yk-auth-refuse-login-when-the-key-cannot-be-used.patch` (commit `f4dd1e1`, 4 added lines, unsigned).
- End-to-end (live, real hardware, Qubes OS 4.3.2, Xen 4.19.6): shipped signed RPM 1.3.1-1.fc41 vs RPM built from the patch with the project spec, `pamtester` against a dedicated PAM service. Stock grants Y1-Y4 and N1 (5 fail-open cases); patched denies them; all valid-token cases (Y5, Y6, Y8, N3, N4 incl. counter advance) still granted. dom0 restored and verified (`rpm -qa`, `/etc/pam.d` checksums identical).
- Stand-in: no physical YubiKey/NitroKey. Scripts in a throwaway USB-role qube answer `ykchalresp` (HMAC-SHA1) and `nitropy` (HOTP); stated in the PR.
- Not tested: the screen locker / lightdm path (deliberately not touched, per lane rules), a physical token.
- Judge changes applied: PR only, title `[low priority] ...`, no `Fixes` line, reproducer is the exact CLI transcript that was run, "not tested live" replaced by the e2e result, raw-log link placeholder, full traces in `<details>` (`traces.md`).
- Placeholder to fill at submission: `<PROOF_URL>` (directory of `proof/i-1/` in the public repo).
- Tracker follow-up (judge): advisory 41 should say that with `login-pass` set the attacker still needs that password (confirmed: Y4 needs the right password).
