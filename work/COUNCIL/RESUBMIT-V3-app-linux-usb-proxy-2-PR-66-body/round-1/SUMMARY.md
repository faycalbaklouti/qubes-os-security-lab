# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body, round 1 (prose, QubesOS/qubes-app-linux-usb-proxy), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If a USB qube reports a device interface code with a non-hex character, listing USB devices in dom0 fails." WITH "A non-hex character in an interface code reported by a USB qube breaks USB device listing in dom0."
- REPLACE "This lasts until the USB qube writes a valid value again or is restarted." WITH "Both failures persist until the USB qube writes a valid value or restarts."
- REPLACE "With this change, an interface code that isn't exactly six lower-case hex digits is treated as the unknown interface (`?******`)." WITH "Interface codes other than six lower-case hex digits now become unknown (`?******`)."
- REPLACE "The device is still listed and the qube still starts. Valid interfaces of the same device are kept." WITH "The device remains listed with its valid interfaces, and the qube starts."
- REPLACE "The issue suggests catching `ProtocolError` instead. That gives the same result for non-hex values, but it doesn't check the length." WITH "Catching `ProtocolError` as suggested in the issue also handles non-hex values but misses length errors."
- REPLACE "The regex check also turns short and upper-case codes into the unknown interface, while today they are padded or accepted." WITH "Short and upper-case codes, currently padded or accepted, also become unknown."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2 with the stock `qubes-usb-proxy-dom0-4.3.6-1` and with the same package rebuilt with this change." WITH "I tested stock `qubes-usb-proxy-dom0-4.3.6-1` and a patched rebuild on bare-metal Qubes OS 4.3.2."
- REPLACE "With the change, the device is listed as `?******: Manuf Serial1` and the qube starts, and a valid `:030101:` is listed as `Keyboard: Manuf Serial1` and the qube starts with both packages." WITH "With the fix, the device appears as `?******: Manuf Serial1` and the qube starts. Both packages list `:030101:` as `Keyboard: Manuf Serial1` and let the qube start."

### Reader

1. This fixes how dom0 handles malformed USB interface codes from a USB qube. A bad code can prevent USB device listing and stop other qubes from starting. The fix marks just the affected interface as unknown.

2. Users cannot list USB devices in dom0 or start any qube with a USB assignment from the affected backend. Both failures persist until the backend corrects the value or restarts.

3. The change replaces any interface code that isn't exactly six lowercase hexadecimal digits with `?******`. It preserves the device and its valid interfaces.

4. Catching `ProtocolError` alone misses length errors, which can cause the client to lose the device's vendor and product names. The stricter format also rejects short and uppercase codes, which the agent never writes.

5. I'd check whether older agents or other supported backends ever produce short or uppercase codes. I'd also check that an unknown interface cannot accidentally match a USB assignment that requires a specific interface class.

6. “Written with AI assistance: AI models reproduced the bug, wrote the fix, test and text, and ran the tests, with nothing checked by hand.”

7. Yes. I'd want to see both failures reproduced and fixed on a live system, and confirm that valid interfaces on the same device still work.
