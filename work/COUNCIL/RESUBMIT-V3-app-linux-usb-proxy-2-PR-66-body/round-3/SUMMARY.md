# Council RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body, round 3 (prose, QubesOS/qubes-app-linux-usb-proxy), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A USB qube reporting a non-hex character in an interface code breaks USB listing in dom0." WITH "A non-hex character in an interface code from a USB qube breaks USB listing in dom0."
- REPLACE "Every qube with a USB assignment from that backend also fails to start." WITH "Every qube with a USB assignment from that backend fails to start."
- REPLACE "Catching `ProtocolError` as the issue suggests handles non-hex values but misses length errors." WITH "The proposed `ProtocolError` handler catches non-hex values but misses length errors."
- REPLACE "In both runs, a throwaway backend qube wrote the QubesDB entries by hand." WITH "Both runs used hand-written QubesDB entries in a throwaway backend qube."
- REPLACE "With the fix, the device appears as `?******: Manuf Serial1` and the qube starts." WITH "With the fix, `qvm-usb list` shows `?******: Manuf Serial1` and the qube starts."

### Reader

1. A malformed USB interface code from a USB qube can break device listing and prevent other qubes from starting. The fix treats each malformed interface as unknown so the rest of the device information remains usable.

2. USB listing fails in dom0, and every qube with a USB assignment from the affected backend fails to start. Both failures persist until the backend corrects the value or restarts. An overlong code also causes the client to lose the device’s vendor and product names.

3. The change replaces any interface code that isn't exactly six lowercase hexadecimal digits with `?******`. It preserves valid interfaces on the same device.

4. Catching `ProtocolError` alone misses length errors. Strict validation covers both cases, and the agent never emits the short or uppercase codes that the change stops accepting.

5. I'd check that older or alternative backends don't emit uppercase or short codes, that replacing an interface with an unknown one doesn't change assignment matching unexpectedly, and that a device with mixed valid and malformed interfaces retains its names and valid interfaces.

6. “Written with AI assistance: AI models reproduced the bug, wrote the fix, test and text, and ran the tests, with nothing checked by hand.”

7. Yes. I'd want to see whether the tests reproduced both the listing and startup failures on a live Qubes system, and whether they covered the length errors that motivated this approach over catching `ProtocolError`.
