# i-1 qubes-app-yubikey: yk-auth fails open on an empty or invalid key

Recommendation: SUBMIT (qubes-issues bug + PR to QubesOS/qubes-app-yubikey). `[low priority]` tag: yes in my opinion (opt-in package plus an unfinished or mistyped setup), judge to confirm.

## Facts
- Upstream: QubesOS/qubes-app-yubikey `main` = `da8f9e368261c7e34e1cfd27ac048c34ca82aaaa` ("version 1.3.1", 2024-08-18). No commit touched `bin/yk-auth` since. Shipped in R4.3 as `qubes-yubikey-dom0-1.3.1-1.fc41` (yum.qubes-os.org r4.3 current, checked 2026-12-12).
- Bug still present: `bin/yk-auth` line 70 compares `"x$correct_response" = "x$response"`. OpenSSL 3.2.6 (`openssl dgst -sha1 -mac HMAC -macopt hexkey:K`) prints nothing and exits 1 for K = "", "abc", "0xINVALIDHEX". `ykchalresp` prints nothing without a token. NitroKey3: an empty HMAC makes the expected OTP `00000000`.
- Duplicates: none. Searched qubes-issues and the repo for yk-auth / yubikey (related but different: #8517, #8859, #8903, app-yubikey#22, #23). Only open PR is app-yubikey#24 (marmarek, spec file only, no overlap with `bin/yk-auth`).
- Design intent: doc `user/security-in-qubes/mfa.rst` says the YubiKey/NitroKey login needs password *and* token, and the shipped `vm` file says sys-usb "is *not* considered trusted". Accepting a login with no token is not intended.

## Threat model (plain)
- Opt-in only: the user must install `qubes-yubikey-dom0` and hand-edit a PAM file. The key file is dom0-root-only, so no attacker sets it to empty; the bug needs the user to have left it as shipped or typed an invalid key.
- In that state the attacker is anyone at the keyboard of the locked machine (no token needed; also needs `login-pass` if the user set one). For NitroKey3 with an invalid secret, the attacker is a compromised sys-usb that prints `00000000` (or someone who plugs in a device that does).
- The user may not notice, because PAM falls through (`default=ignore`) to the normal dom0 password, which keeps working.
- Not a default-install issue and not a QSB. It is a real fail-open in an authentication helper with a 4-line fix.

## Fix
`patch/0001-yk-auth-refuse-login-when-the-key-cannot-be-used.patch` on `da8f9e3` (commit `f4dd1e12f363623fcc241c5b4306b0d38fc2776a`, unsigned, author faycalbaklouti <133955468+...>). Two checks, 4 added lines:
- YubiKey: `[ -n "$correct_response" ] || exit 1` before the comparison.
- NitroKey3: `[ "${#hmac}" -eq 64 ] || exit 1` before computing the OTP.
The earlier tracker patch (`patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-yubikey-main.patch`, +78/-44, also changed sg quoting, file modes, input validation, counter write) is not proposed: too big for one problem.

## Evidence (tier: harness, Fedora 41 container; not live dom0)
- `tests/run-in-container.sh`: installs the real `yk-auth`, the real `/etc/pam.d/yubikey`, a PAM service `auth include yubikey` + `auth required pam_deny.so`, drives it with `pamtester` as root (pam_exec, `sg qubes` path). Stubs: `qvm-run` (runs last arg with sh -c), `ykchalresp` (real HMAC only while a token file exists), `nitropy` (real HOTP or a fixed reply), `sudo` (container has none).
- Versions: OpenSSL 3.2.6, pam-1.6.1-8.fc41, pamtester-0.1.2-27.fc41 (dom0 R4.3 is Fedora 41 based).
- `logs/pam-before-after.log`: upstream 5 MISMATCH (Y1-Y4 granted, N1 granted); patched 15/15 ok, including the regression cases (valid key + token, `AA BB CC` form, login-pass right/wrong, NitroKey OTP and counter advance).
- `logs/shellcheck-{base,work}.txt`: shellcheck 0.10.0 clean on both (the project's only CI check).
- Not tested: live dom0, real YubiKey/NitroKey, xfce4-screensaver/lightdm. The lab dom0 does not have the package.

## Notes for the judge
- The advisory text (41-MEDIUM) says "NO password, even when login-pass is enabled". That is wrong: with `login-pass` set, the attacker still needs that password (case Y4 uses the right password). The kit texts do not repeat it. Proposed tracker correction: change "with NO YubiKey and NO password (even when login-pass is enabled)" to "with no YubiKey (and only the YubiKey login password, if one is set)".
