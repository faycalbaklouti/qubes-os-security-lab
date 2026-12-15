# Facts for the PR #66 description (D1 list)

For the prose step: write the description again from these facts and the final diff (pr66.diff), not from the old body. Title stays: `q-dev: treat a malformed USB interfaces value as unknown [bug:mid]`. Placement: V = visible, F = fold, P = proof page only, X = leave out.

## Symptom (V)
One malformed `interfaces` value from a USB qube makes `qvm-usb list` fail in dom0 and stops every qube that has a USB assignment from that USB qube from starting. Stock 4.3.6 lines: `Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.` and, in qubesd's journal, `Start failed: Invalid characters in interface encoding`.

## Who and when (V, one clause)
It takes a modified or compromised USB qube: the VM side copies udev's `ID_USB_INTERFACES` (qubes-linux-utils `udev/udev-usb-add-change`), which udev writes as six lower-case hex digits per interface. It lasts until the value is fixed or the USB qube restarts. Reported by another user as QubesOS/qubes-issues#11339 (P: default).

## Cause (V)
`_load_interfaces_from_qubesdb()` passes each token through `_sanitize(..., safe_chars=string.hexdigits)`, which replaces a non-hex character with `_`. `DeviceInterface(..., devclass="usb")` rejects `_` with `ProtocolError`, and nothing catches it.

## The change (V)
A token of exactly six lower-case hex digits is used as before. Any other token becomes the unknown interface (`?******`), so the device is still listed and the qube still starts.

## Why this design (V, short: the issue suggested catching ProtocolError, so a maintainer may ask)
The value is checked with a regex, like the other QubesDB values in core3ext.py, instead of catching the exception. The same check also turns every other malformed token into unknown: upper-case, shorter, longer or escaped ones. Today an upper-case token shows as "USB device", and an over-long one makes `qvm-usb` print `Invalid length of interfaces='u03010100' (is 9, expected multiple of 7)` and lose the device description. udev never writes such tokens.

## Verification (V: one or two sentences plus the decisive lines; F: full runs)
- Bare-metal Qubes OS 4.3.2: stock `qubes-usb-proxy-dom0-4.3.6-1` against the same package rebuilt with this change. A throwaway backend qube writes the QubesDB entries by hand (`qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'`).
- Stock: `qvm-usb list` fails and `qvm-start` of the qube with the assignment fails as above. With the change: `qvm-usb list` shows `?******: Manuf Serial1` and the qube starts (`[exit 0]`).
- Normal use: with `:030101:` both packages list `Keyboard: Manuf Serial1` and start the qube with the assignment.
- Unit: the new `test_090_invalid_interfaces` fails on main with `ProtocolError`; `TC_30_USBProxy_core3` passes 16/16 with the change.
- The changed function is the same on main and in 4.3.6, so the package test covers the code in this PR (V, one clause).
- Test record (the proof link): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md
- F: one fold per run (stock, then with the change, each starting with the normal-use check) and one fold with the unit output, copied from that record. Map the throwaway qube names to role names in the folds and say so once in the fold summary (`e2e-u2v-usb` -> `usb-test`, the backend; `e2e-u2v-fe` -> `work`, the qube with the assignment); drop the host name line.

## Limits (V, at most one sentence)
No real device can produce such a value, so the test writes the QubesDB entries by hand; the two `Traceback` lines in both journal extracts are the failed attach of that fake device.

## References (V, trailer)
`Fixes QubesOS/qubes-issues#11339`

## Model line (V, trailer before the disclosure; check against the records before posting)
Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by <prose model>.
Sources: finding and verification from RESUBMIT-ATTRIB/attribution-v1.json (EXP-U2, EXP-U2-ver); patch from EXP-U2-ver (mkpatch01.py applies exactly this hunk and test; EXP-U2-sub committed it unchanged); review = the shape round RESUBMIT-CODE-usb-proxy-w2-PR66 (models from its SUMMARY.md, actual models column); the keep decision by Claude Opus 5.5 (this lane).

## Leave out (X)
KSM state, host and lab names, RPM names beyond the package and release, build steps and checksums, the 15 Dec re-check (unit arms against main 9d4e53d and core-admin main, CI's mypy job: all clean; internal evidence for the judge in logs/), the upstream revert of fbe494a2 (unrelated to this function), the "devices_denied" discussion, how the bug was found.
