Title: CTAP proxy: a second registered security key can't sign in (CTAP2)

### Qubes OS release

Qubes OS 4.3 (qubes-ctap 2.0.8)

### Brief summary

When a site lists more than one credential for an account (for example a main key and a backup key), only the key that holds the first credential in the list can sign in through the CTAP proxy. Any other key is reported as not registered.

Since 2.0.8 (0df9e9b, "send trimmed allow_list"), sys-usb gives the key only the credential named in the `u2f.Authenticate+<hash>` argument. The client proxy makes one `u2f.Authenticate` call per credential, but it returns the first answer it gets. A key that doesn't hold the first credential answers `CTAP2_ERR_NO_CREDENTIALS` (0x2E), and the proxy hands that to the browser without asking about the other credentials.

### Steps to reproduce

1. Register two security keys, A and B, on one account.
2. Plug in only key B (in sys-usb).
3. Sign in from a client qube that uses the CTAP proxy, with a client that sends both credentials in one CTAP2 request (python-fido2 does this when the key reports `maxCredentialCountInList` > 1; YubiKey 5 keys report 8).

### Expected behavior

The proxy asks the key about credential A, then credential B, and key B signs in.

### Actual behavior

Only credential A is tried. python-fido2 2.2.1 fails with `DEVICE_INELIGIBLE (CTAP error: 0x2E - NO_CREDENTIALS)`. With key A plugged in, or with B listed first, sign-in works.

### Additional information

Reproduced with a test harness, not with real keys: python-fido2's `Fido2Client` talks to the real proxy handler, which calls the real sys-usb `u2f.Authenticate` handler and `mux()` (qrexec simulated in-process), which talk to a software key that holds only credential B.

| qubes-app-u2f | What the key sees | Result |
|---|---|---|
| 2.0.7 (941f0d5) | [A, B] | signs in with B |
| 2.0.8 / main (c3e581b) | [A] only | DEVICE_INELIGIBLE |
| PR #43 head (35ed560) | [A] only | DEVICE_INELIGIBLE |
| main + fix | [A], then [B] | signs in with B |

Not tested with a real browser, a real key, or on a live Qubes system. Fix: QubesOS/qubes-app-u2f#PR

Written with AI assistance.
