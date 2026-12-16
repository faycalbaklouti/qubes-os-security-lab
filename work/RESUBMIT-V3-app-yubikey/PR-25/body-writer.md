With the package enabled, the YubiKey check at dom0 login passes with no YubiKey plugged in if the key file is still the shipped placeholder or the key isn't valid hex, for example `abc`. In that case openssl prints nothing. `ykchalresp` also prints nothing without a YubiKey, so `yk-auth` compares two empty strings, and they match. NitroKey3 has the same gap: with an invalid secret the HMAC is empty, so the expected OTP becomes `00000000`, and the USB qube only has to print that.

With this change, `yk-auth` fails when the expected YubiKey response is empty, or when the NitroKey3 HMAC isn't 64 hex characters. Valid setups behave as before. A configured `login-pass` was still required even before the fix, so the bug only skips the second factor.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 on real hardware. I tested the shipped qubes-yubikey-dom0 1.3.1-1.fc41 first, then an RPM built from this branch. I used `pamtester` with a test PAM service that includes `yubikey`, and a throwaway qube where small scripts stood in for `ykchalresp` and `nitropy`. The shipped placeholder, `abc`, `0xINVALIDHEX` and an invalid NitroKey secret were granted before and denied after. Normal use didn't change: a valid key is granted with the token and denied without it, `login-pass` works, and NitroKey3 accepts the right OTP and rejects a wrong one. I didn't test lightdm, the screen locker, or a physical YubiKey or NitroKey. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c8e9380799b9b9636e563e3f0e7e6114e2964d9e/proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md).

</details>

<details><summary>Before (shipped 1.3.1-1.fc41)</summary>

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

</details>

<details><summary>After (RPM built from this branch)</summary>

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

The `yk-auth` line ran with the shipped placeholder key file and no YubiKey.

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
