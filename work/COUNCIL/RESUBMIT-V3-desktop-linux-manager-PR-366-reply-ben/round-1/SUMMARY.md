# Council RESUBMIT-V3-desktop-linux-manager-PR-366-reply-ben, round 1 (reply, QubesOS/qubes-desktop-linux-manager), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-r1.txt: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 35 s |
| reader reply-r1.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 75 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-r1.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-PR-366-reply-ben/round-1/cut-reply-r1.txt` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Both, I think, but the escaping in the client is needed either way." WITH "Both, but the client still needs to escape markup."
- REPLACE "Block devices already replace characters outside a safe set in `qubes/ext/block.py`, and the USB proxy does the same with a set that includes all printable ASCII." WITH "`qubes/ext/block.py` already replaces characters outside a safe set. The USB proxy does too, but allows all printable ASCII."
- REPLACE "Tightening that set to drop `<` and `>` is a reasonable change in qubes-app-linux-usb-proxy, and it would cover every client." WITH "Dropping `<` and `>` in qubes-app-linux-usb-proxy makes sense and would cover every client."
- REPLACE "It can't take `&` though: usb.ids alone has 175 lines with it" WITH "Keep `&`, though: it appears on 175 lines in usb.ids"
- DELETE ", "Wireless Mouse & Keyboard""
- REPLACE "A plain `&` makes `Pango.parse_markup()` fail, and a `set_markup()` that fails leaves the label empty, so on `main` a real device with `&` in its usb.ids name probably shows an empty row today." WITH "`Pango.parse_markup()` rejects a plain `&`, and `set_markup()` leaves the label empty on failure. On `main`, a device with `&` in its usb.ids name probably shows an empty row."
- REPLACE "Escaping right before `set_markup()` is the normal GTK rule for any text inserted into markup, so I'd keep this PR as it is and treat a stricter safe set as a separate change." WITH "GTK's usual rule is to escape all text just before `set_markup()`. I'd keep this PR as is and tighten the safe set separately."

### Reader

1. The reply argues for filtering device descriptions at the source and escaping them in the client. It recommends keeping this PR and tightening the USB proxy’s character filter separately.

2. Users may see an empty device row when a USB device name contains `&`. The reply confirms that Pango rejects the markup but describes the empty row on `main` as probable.

3. The PR escapes device text before passing it to `set_markup()`.

4. Filtering at the source protects every client, but legitimate names from dom0’s hardware database contain `&`. The client still needs to escape those names for Pango.

5. I’d check whether a device named `AT&T Paradyne` actually produces an empty row on `main`, whether the patch displays the name correctly, and whether intentional formatting still works.

6. “Written with AI assistance (Claude Opus 5.5 read the code and ran the Pango check, Claude Fable 5.1 drafted the reply).”

7. Yes, if available. I’d want to see whether the empty row was reproduced in the actual device menu. The reply has no “Testing and verification” section.
