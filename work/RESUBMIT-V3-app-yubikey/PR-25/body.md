Dom0 login passes the YubiKey check without a token if the package is enabled and the key file is still the shipped placeholder or the key isn't valid hex. `yk-auth` matches the empty strings returned by openssl and `ykchalresp`. For NitroKey3, an invalid secret produces an empty HMAC, so the USB qube need only print the expected OTP `00000000`.

`yk-auth` now fails if the expected YubiKey response is empty or the NitroKey3 HMAC isn't 64 hex characters. The bug skips only the second factor. A configured `login-pass` is still required.

<details><summary><strong>Testing and verification</strong></summary>

On real Qubes OS 4.3.2 hardware, I tested the shipped qubes-yubikey-dom0 1.3.1-1.fc41, then this branch's RPM (full logs on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c8e9380799b9b9636e563e3f0e7e6114e2964d9e/proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md)). I ran `pamtester` on a test PAM service including `yubikey`, with scripts in a throwaway qube in place of `ykchalresp` and `nitropy`. The shipped placeholder, `abc`, `0xINVALIDHEX` and an invalid NitroKey secret were granted before and denied after. Before and after, a valid key required the token, `login-pass` worked, and NitroKey3 accepted only the right OTP. I didn't test lightdm, the screen locker, or a physical YubiKey or NitroKey.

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

Both `yk-auth` runs used the shipped placeholder and no YubiKey.

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
