# qubes-issues#11379: usb-proxy unit tests for the detach bug

dom0 reported an attached USB device with the frontend qube as its backend, so detaching the device failed ([QubesOS/qubes-issues#11379](https://github.com/QubesOS/qubes-issues/issues/11379)). The unit tests compare qubes-app-linux-usb-proxy `main` at 4591e95c with the fix available then. They ran in a container, not on a Qubes OS system.

Status on 18 December 2026: closed as completed on 16 December 2026, after marmarek's revert [`9d4e53d`](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2) had removed the faulty cache lookup from `main` on 15 December. [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) now brings the cache lookup back with the backend fixed, and its current version is tested in [its own record](../QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md).

## Result

| Run | Result |
|---|---|
| `main` 4591e95c | the two new tests fail |
| with the fix (patch 01 in the log) | all selected tests pass |

Failing tests on `main`:

- `test_list_attached_uses_backend_domain_not_untrusted_frontend`
- `test_detach_usb_succeeds_and_calls_backend_usb_detach`

The log starts:

```text
## post-fix (patch 01 applied)
16 passed, 17 deselected, 5 warnings in 1.41s
18 passed, 1 warning in 1.06s
## pre-fix
15 passed, 17 deselected, 5 warnings in 1.39s
E           qubesusbproxy.core3ext.QubesUSBException: Device sys-usb:1-1 not connected to VM front-vm
```

## Files

The file retains the test run's original contents and scratch paths. Only lab host names, addresses and instance IDs would have been replaced.

- [`f1-tests.txt`](f1-tests.txt), 578 bytes: the pytest summary of both runs

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
