Title: client: try the next credential on CTAP2_ERR_NO_CREDENTIALS

With two or more credentials in a GetAssertion allow list, only the key that holds the first one can sign in. Since 0df9e9b, sys-usb passes the key just the credential named in the qrexec argument. Any other key answers `CTAP2_ERR_NO_CREDENTIALS`, and `handle_fido2_get_assertion()` returned that to the browser instead of trying the next credential. A backup key can't sign in.

Now the proxy moves on to the next credential when the key answers NO_CREDENTIALS. It returns NO_CREDENTIALS only if no credential matched. Each credential still gets its own `u2f.Authenticate+<hash>` call and policy check, and sys-usb still trims the list.

Fixes QubesOS/qubes-issues#ISSUE

Testing: the new `test_handle_fido2_get_assertion_tries_next_credential` fails on main. The full suite passes (75 tests), pylint is 10/10 with the project rcfile, and mypy is clean. An end-to-end harness connects python-fido2 2.2.1's `Fido2Client` to this proxy, the real sys-usb `u2f.Authenticate` handler and `mux()`, with a software key holding only the second credential. It fails on main with `DEVICE_INELIGIBLE (0x2E)` and signs in with this change. Not tested with a real browser, a real key, or on a live Qubes system.

This touches the same function as #42 and #43, so it conflicts with them in a few lines. The same change rebased on #43 passes that branch's suite, and I can rebase if #43 goes in first.

Written with AI assistance.
