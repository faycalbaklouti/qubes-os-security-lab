# PR #66: keep the code

QubesOS/qubes-app-linux-usb-proxy#66, "q-dev: treat a malformed USB interfaces value as unknown [bug:mid]", head 2fcea6ec, tree 8de59312. Decided by Claude Opus 5.5 as the code author for this lane (the writer gate picked Opus 5.5 because Fable 5.2 access is constrained). The code itself was written by Claude Fable 5.2 (lane EXP-U2-ver). Evidence: EVIDENCE-66.md.

## Owner note (C1.2)
1. Owner: `USBDevice._load_interfaces_from_qubesdb()` in qubesusbproxy/core3ext.py. It is the only code that reads `/qubes-usb-devices/<port>/interfaces` from the backend qube's QubesDB and turns it into `DeviceInterface` objects, in dom0 where the untrusted value enters.
2. Existing pieces it reuses: the module-level regexes the file already uses for other QubesDB values (`usb_device_re`, `usb_connected_to_re`, `usb_device_hw_ident_re`) and `DeviceInterface.unknown()`, already the default at the top of the same function; the test uses the existing `usb_device_with_desc()` fixture in `TC_30_USBProxy_core3`.
3. Siblings: `attachment` checks `connected-to` with `usb_connected_to_re`, and `_load_desc_from_qubesdb()` checks `desc` with `usb_device_hw_ident_re`, falling back to "unknown" values. The interfaces loader was the one QubesDB value checked only by `_sanitize()`, whose "_" replacement `DeviceInterface` rejects.
4. Places this patch changes: one regex next to the other three, and the list comprehension in `_load_interfaces_from_qubesdb()`. No other caller computes the interface list.

## Why keep
- It fixes the user-reported problem (QubesOS/qubes-issues#11339, filed on 4 Dec by another reporter, triaged `P: default`): one bad token from a USB qube makes `qvm-usb list` fail and stops qubes with a USB assignment from that backend from starting. The issue's expected behaviour is that a malformed value is "treated as an unknown interface"; that is what the change does.
- It is the smallest change in the owner that I would write: 8 added and 4 removed lines in one function (2 of them the regex and its comment), one 16-line test in the existing class with the existing fixture, no new helper, no new dependency. CI's mypy job and the style checker are clean, and the three arms hold with the installed core-admin 4.3.53 and with core-admin main.
- It is an allow-list of the exact format the VM side writes (udev's `:%02x%02x%02x` per interface), the form the family guide asks for ("Allow-lists, never deny-lists").

## Alternatives I rejected
- Catch `ProtocolError` around the existing `_sanitize()` call (the issue's suggestion): the comprehension becomes a loop with a try/except (about 11 added and 7 removed lines), an exception becomes control flow for untrusted input, and over-long tokens still produce an encoding that `qvm-usb` rejects on the client side.
- Replace the "_" from `_sanitize()` with "*": one line, but it depends on `_sanitize()`'s replacement character and turns garbage into partial wildcards that no real device reports.

## Behaviour beyond the crash (stated in the PR now, to be kept in the new text)
Upper-case, shorter, longer and `\xNN`-escaped tokens now become `DeviceInterface.unknown()` too. Before, they gave "USB device", a "*"-padded code, the client-side length error, or a decoded code. udev never writes such tokens, so only a modified USB qube sees the difference.

## What changes: one clause of the commit message
The shape round (GPT 6.3 Astra) pointed out that "stopped every qube with a USB assignment from that backend" says more than the run showed. core-admin main checks an assignment's port before its device_id, so a qube assigned to a healthy device on another port still starts. The message now says "stopped a qube with a USB assignment for that device from starting". New commit 75b247b8: same tree 8de59312, same parent 4591e95c, same author and author date, unsigned (the judge signs it). The code is unchanged, so the end-to-end run and the unit arms still apply.

Upstream main moved to 9d4e53d (the revert of fbe494a2), which doesn't touch this function. The branch still merges cleanly and CI tests the merge, so it isn't rebased. `git diff --shortstat` against the base: 2 files changed, 24 insertions(+), 4 deletions(-) before and after.

## What the judge does
Sign 75b247b8 and force-push it once (push.md), then have the PR description written again from FACTS.md (it lacks the `Models used:` line and its folds carry lab qube names), then edit it in place once. Kind stays `bug`: the effect is a denial of service by a compromised USB qube, which Qubes OS doesn't classify as a security issue.
