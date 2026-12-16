# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body, round 2 (prose, QubesOS/qubes-app-linux-usb-proxy), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A non-hex character in an interface code reported by a USB qube breaks USB device listing in dom0." WITH "A USB qube reporting a non-hex character in an interface code breaks USB listing in dom0."
- REPLACE "Both failures persist until the USB qube writes a valid value or restarts." WITH "Both persist until the USB qube writes a valid value or restarts."
- REPLACE "Catching `ProtocolError` as suggested in the issue also handles non-hex values but misses length errors." WITH "Catching `ProtocolError` as the issue suggests handles non-hex values but misses length errors."
- REPLACE "With `:zz0101:`, the stock package fails `qvm-usb list` and the qube with the assignment stays Halted." WITH "With `:zz0101:` on stock, `qvm-usb list` fails and the qube with the assignment stays Halted."
- REPLACE "The full logs are on the [proof page]" WITH "Full logs: [proof page]"
- REPLACE "The per-commit unit runs and the two unrelated core packages in the patched run are on the [addendum page]" WITH "Per-commit unit runs and the two unrelated core packages in the patched run: [addendum page]"

### Reader

1. A malformed USB interface code from one USB qube can break USB listing in dom0 and prevent other qubes from starting. The fix treats the malformed interface as unknown while keeping the rest of the device information usable.

2. Anyone listing USB devices in dom0 loses the listing. Every qube with a USB assignment from the affected backend fails to start until that backend corrects the value or restarts. Overlong codes also cause the client to lose the device's vendor and product names.

3. It replaces each interface code that isn't exactly six lowercase hexadecimal digits with `?******`. The device and its valid interfaces remain listed, and the assigned qube can start.

4. Catching `ProtocolError` alone would miss length errors. Checking the format covers both cases. The stricter handling of short and uppercase codes is justified because the agent never emits them.

5. I'd check that an invalid interface can't affect how valid interfaces on the same device are classified, that assignment matching still behaves correctly for unknown interfaces, and that older agents follow the stated format.

6. “Written with AI assistance: AI models reproduced the bug, wrote the fix, test and text, and ran the tests, with nothing checked by hand.”

7. Yes. I'd want to see both the listing and startup failures reproduced and fixed on a live system, along with a normal USB assignment that still works.
