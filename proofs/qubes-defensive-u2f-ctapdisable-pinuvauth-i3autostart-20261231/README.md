# Defensive fixes for qubes-app-u2f and the i3 autostart script

### Brief summary

This bundle holds 14 small patches for two Qubes OS repositories. They fix reliability bugs in the FIDO2 proxy of the browser qube and in the i3 autostart script. No security impact is claimed. Each fix is a separate commit from its tests.

### Patches

| Repository | Base | Patches | What breaks without them |
|---|---|---|---|
| `qubes-app-u2f` | `c3e581b` | 12 | An administrator who creates both disable files still gets CTAP2 requests served. A denied `ctap.ClientPin` does not hide the PIN protocols from the browser. An unparsable CBOR request gets a two-byte APDU status and, in the proxy, no answer at all. A disabled CTAP2 is answered with a two-byte APDU status that cannot be sent as a CTAP2 error, and a CTAP1 request is answered as CBOR when only CTAP1 is disabled. |
| `qubes-desktop-linux-i3-settings-qubes` | `7eb0a20` | 2 | Only a single directory works in `XDG_CONFIG_DIRS`. The first `[Desktop Action]` group of an autostart file replaces the application. |

Patches are in `patches/<repository>/` and apply in order with `git am`. `trees.json` lists the commits and the tree each series produces.

### What each fix does

- The CTAP2 disable file was only read when the CTAP1 file was missing. Both files are now read independently.
- The proxy removes the PIN protocols from the `GetInfo` answer when `ctap.ClientPin` is denied. The wrapper kept sending the original bytes, so the browser never saw the change. It now forgets them when its data is replaced. It also leaves an error answer alone.
- `InvalidRequest` built its bytes from hex digits and failed for codes such as 0x01. It now uses `int_to_bytes()`, which gets a type annotation so that mypy still passes.
- A CBOR request that cannot be parsed is refused with `INVALID_COMMAND`, a single byte. An unparsable APDU keeps `WRONG_DATA`.
- The first byte of a request now picks CTAP1 or CTAP2 before the disable files apply. A disabled CTAP1 gives the APDU status 0x6985, a disabled CTAP2 gives the one-byte error `OPERATION_DENIED`, and an empty request gets `INVALID_COMMAND`. A request over `CTAPHID_CBOR` always gets a one-byte CTAP2 error.
- The CTAPHID emulation caught only `ApduError`. A refused CBOR request now gets its CTAP2 error as the status byte of a `CTAPHID_CBOR` response.
- `qubes-i3-xdg-autostart` splits `XDG_CONFIG_DIRS` on colons. It also stops reading a desktop file at the next group header.

### Scope

Other bundles already cover the `CTAPHID_CBOR` command of successful responses, multi-key assertions, frame padding, ClientPIN permission keys and the mux timeout. These patches do not touch those hunks. The patches here apply to the base commits alone.

The audit scripts ran against a stub of `fido2` in which `CtapError` rejects unknown codes. The real library accepts them, so the bugs appear as a two-byte status and a missing answer, not as a `ValueError`. A real `Info` object also always has key 6, so `KeyError` cannot happen with it. The `pop()` protects only other mappings.

### Harness

`harnesses/i3_autostart_harness.py` sources the autostart script, waits for the jobs it started and reads one log file. The four scenarios are a list of config directories, a single directory, and two desktop files with an action group. One action group has its own name and exec key, the other only an exec key. The harness fails on the base and passes on the patched tree.

### Verification

`QUBES_REPOS_DIR=<directory with the two repositories> ./verify.sh` clones each repository at its base, applies the series and compares the tree with `trees.json`. For `qubes-app-u2f` it runs the tests on the base, on the patched tree and on the patched tree with only the fixes reverted. It also runs them at every commit of the series and compares `pylint` and `mypy`. The new tests must pass on the patched tree and fail on the reverted one. `verification.log` is the output of one run.

Not covered:

- The `qubes-app-u2f` tests use fake devices. Nothing ran against a physical FIDO2 token, a browser or a Qubes OS release.
- Nothing ran inside an i3 session.
- `test_systemd_notify.py` fails when the temporary directory path is long, because a socket path gets too long. `verify.sh` ignores it. `pylint` reports two messages on the base and on the patched tree, so its job fails on both.

Written with AI assistance: Gemini 4 Neon found the defects, Claude Sonnet 5.5 wrote the patches, tests, harness and this text, and Gemini 4 Carbon reviewed them, without hand checks.
