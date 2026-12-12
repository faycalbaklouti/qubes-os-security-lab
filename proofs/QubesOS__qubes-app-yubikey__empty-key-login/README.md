# qubes-app-yubikey: yk-auth accepts logins when the key file is empty or invalid (end-to-end proof)

`yk-auth` grants the login with no YubiKey when `yk-secret-key.hex` is still the shipped comment-only file or holds a key that isn't valid hex, and the NitroKey3 path does the same for an invalid `nk-hotp-secret` when the USB qube prints `00000000`. The patch (upstream `da8f9e3` + `f4dd1e1`, 4 lines) denies those cases; valid setups keep working.

## Environment

- Real hardware, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1, qubes-core-dom0 4.3.53, PAM 1.6.1, OpenSSL 3.2.6 (all in `run.log`).
- Before: the shipped `qubes-yubikey-dom0-1.3.1-1.fc41.noarch.rpm` from `yum.qubes-os.org/r4.3/current`, installed with its signature checked (key `1c3d9b627f3fada4`). `/usr/bin/yk-auth` sha256 `890efd49...`; a build of `da8f9e3` with the package's spec gives the same file.
- After: `qubes-yubikey-dom0-1.3.1-1.e2epatched.fc41` built from `f4dd1e1` with `rpm_spec/qubes-yubikey-dom0.spec.in`, installed over it with `dnf`. `/usr/bin/yk-auth` sha256 `abef54af...`.
- PAM: a dedicated test service `/etc/pam.d/e2e-k1a-yktest` (`auth include yubikey`, `auth required pam_deny.so`, `account required pam_permit.so`), exercised with `pamtester 0.1.2`. `system-auth`, `login`, `lightdm` and the screen locker were not touched.
- Token qube: a throwaway Fedora 44 qube named in `/etc/qubes/yk-keys/vm`. No physical YubiKey or NitroKey: `usb-qube-standin-setup.sh` installs a `ykchalresp` stand-in (HMAC-SHA1 of the challenge with the test key, error when "unplugged") and a `nitropy` stand-in (HOTP-SHA256, 8 digits, or a fixed reply). These are what dom0's `yk-auth` talks to through `qvm-run`.
- KSM: off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing in this test depends on it.

## Result

| Case (no token unless noted) | 1.3.1 shipped | patched |
|---|---|---|
| Y1 shipped key file | granted | denied |
| Y2 key `abc` | granted | denied |
| Y3 key `0xINVALIDHEX` | granted | denied |
| Y4 shipped key file, `login-pass` set, right password | granted | denied |
| Y5/Y6 valid key + token (also `AA BB CC` form) | granted | granted |
| Y7 valid key, no token | denied | denied |
| Y8/Y9 valid key + token + `login-pass`, right / wrong password | granted / denied | granted / denied |
| N1 invalid NitroKey secret, USB qube prints `00000000` | granted | denied |
| N2 invalid NitroKey secret, no reply | denied | denied |
| N3/N4 valid NitroKey secret, right OTP (dom0 counter 1 -> 2) | granted | granted |
| N5 valid NitroKey secret, wrong OTP | denied | denied |
| CLI: `echo -n anything \| /usr/bin/yk-auth` with the shipped key file | exit 0 | exit 1 |

dom0 was restored afterwards: both packages removed, the test PAM service and `/etc/qubes/yk-keys` deleted, `rpm -qa` and the checksums of `/etc/pam.d` identical to the state before the test (end of `run.log`).

## Files

- `run.sh`: the whole test (install, cases, swap, restore). Run in dom0 as root under `flock /root/e2e/LOCK`.
- `run.log`: its output.
- `usb-qube-standin-setup.sh`: the token stand-ins in the USB-role qube.
- `setup-attempts/`: two earlier runs with test-setup mistakes, kept for transparency: the first appended the qube name to the shipped `vm` file instead of replacing `sys-usb`, the second had an `ykchalresp` stand-in that needed `openssl`, which the qube doesn't have. Both made the valid-token cases fail in both builds; the fail-open cases were the same as in the final run.

`patch/0001-yk-auth-refuse-login-when-the-key-cannot-be-used.patch`: the patch exactly as tested (applies with `git am`). `traces.md`: the full traces of the runs, as quoted in the submission.
