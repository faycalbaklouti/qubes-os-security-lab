# FACTS: QubesOS/qubes-app-yubikey#25

Title (unchanged): yk-auth: refuse login when the key cannot be used [bug:mid]
Kind: bug, not sec, so no security-grounds paragraph. The precondition is an unfinished or mistyped key file in dom0, which nothing outside dom0 can write.

## Symptom (visible, sentence 1 names no file or variable)
- The YubiKey check of the dom0 login passes with no YubiKey plugged in when the configured secret is still the shipped placeholder (a file with only comments) or isn't valid hex, for example `abc` or `0xINVALIDHEX`.
- The NitroKey3 check has the same gap: when no HMAC can be computed from the configured secret (an invalid secret, for example), the expected OTP becomes `00000000`, so the USB qube only has to print that.

## Who is affected, when (visible)
- Users who installed and enabled the package but left the key file unfinished or mistyped the key. Valid setups aren't affected.
- Limitation (one visible sentence): if a login password is configured (`login-pass`), it is still required; only the second factor is lost.

## Cause (visible, one sentence)
- openssl prints nothing for an empty or invalid hex key, and `ykchalresp` prints nothing without a YubiKey, so `yk-auth` compares two empty strings, and they match. For NitroKey3 the HMAC comes out empty, and the OTP digits computed from an empty digest are all zero.

## The change (visible)
- `yk-auth` now exits with failure when the expected YubiKey response is empty, or when the NitroKey3 HMAC isn't 64 hex characters, before the digits are taken from it. Each check sits right after that path computes its expected value. Valid setups behave as before.
- One commit, 4 added lines in `bin/yk-auth`.

## Verification (bold Testing and verification fold, 3 to 5 plain sentences)
- Ran on Qubes OS 4.3.2 on real hardware: first the shipped qubes-yubikey-dom0 1.3.1-1.fc41 from the r4.3 current repository, then an RPM built from this branch with the package's own spec.
- Method: `pamtester` against a test PAM service that includes `yubikey`. The token qube was a throwaway qube where small scripts stood in for `ykchalresp` and `nitropy`. No physical YubiKey or NitroKey was used.
- Result: the unusable-key cases (shipped placeholder, `abc`, `0xINVALIDHEX`, shipped placeholder with `login-pass` and the right password, invalid NitroKey secret with the USB qube printing `00000000`) were granted before and denied after.
- Normal use was the same before and after: a valid key with the token (also in the `AA BB CC` form) granted, a valid key without the token denied, `login-pass` right granted and wrong denied, NitroKey3 right OTP granted with the counter advancing, wrong OTP denied. shellcheck is clean before and after.
- Not tested: lightdm and the screen locker themselves (only the `yubikey` PAM stack they include), and the old `yk-` config file names (the patch doesn't change how config files are read).
- Proof page (all cases, full logs, test script, stand-in scripts, dom0 restore check): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c8e9380799b9b9636e563e3f0e7e6114e2964d9e/proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md

## Decisive lines: two plain folds, before and after (verbatim from run.log / traces.md on the proof page)

Before (shipped 1.3.1-1.fc41):
```
Y1   shipped key file (comment only), no YubiKey                    granted
Y5   valid key, YubiKey present                                     granted
Y7   valid key, no YubiKey                                          denied
N1   NitroKey secret invalid, USB qube replies 00000000             granted
N3   NitroKey valid secret, right OTP (counter 1)                   granted
N5   NitroKey valid secret, wrong OTP                               denied

$ echo -n anything | /usr/bin/yk-auth; echo "exit status $?"
exit status 0
```

After (RPM built from this branch):
```
Y1   shipped key file (comment only), no YubiKey                    denied
Y5   valid key, YubiKey present                                     granted
Y7   valid key, no YubiKey                                          denied
N1   NitroKey secret invalid, USB qube replies 00000000             denied
N3   NitroKey valid secret, right OTP (counter 1)                   granted
N5   NitroKey valid secret, wrong OTP                               denied

$ echo -n anything | /usr/bin/yk-auth; echo "exit status $?"
exit status 1
```
(The CLI line ran with the shipped placeholder key file and no YubiKey. Its stderr lines `Yubikey core error: no yubikey present` and `MAC parameter error "hexkey:"` appear in both runs and can be left out.)

## References
- No issue was filed, so there is no `Fixes` line. Don't mention #23 or #24; they are about a different file.

## Disclosure (added by the lane after the writer, last line)
Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
