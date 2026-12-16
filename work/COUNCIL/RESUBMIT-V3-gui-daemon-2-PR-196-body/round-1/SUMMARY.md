# Council RESUBMIT-V3-gui-daemon-2-PR-196-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 49 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-196-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qubes-guid exits, and all windows of the qube disappear, when `_NET_CURRENT_DESKTOP` points past the end of `_NET_WORKAREA`." WITH "If `_NET_CURRENT_DESKTOP` points past `_NET_WORKAREA`, qubes-guid exits and all the qube's windows disappear."
- REPLACE "The cause is that `update_work_area()` starts reading `_NET_WORKAREA` at the current desktop's entry." WITH "`update_work_area()` starts reading at the current desktop's entry."
- REPLACE "If that offset is past the end of the property, the X server answers BadValue, and `x11_error_handler()` treats that as fatal." WITH "For an offset past the end, the X server returns BadValue, which `x11_error_handler()` treats as fatal."
- DELETE "xfwm4 4.18 doesn't when it switches from 4 workspaces to 1, so I produced it by setting the properties by hand."
- REPLACE "Fix this by reading the property from offset 0 up to the current desktop's entry, and then using that entry." WITH "Read from offset 0 through the current desktop's entry and use that entry."
- REPLACE "I didn't ignore BadValue in `x11_error_handler()` instead. That handler is global and would hide real errors from other requests, and the failed read would still make qubes-guid exit." WITH "Ignoring BadValue in the global `x11_error_handler()` would hide errors from other requests. The failed read would still make qubes-guid exit."
- REPLACE "At start-up qubes-guid has no previous work area yet. So I think a property that is too short still ends it there." WITH "At startup, qubes-guid has no previous work area, so I think it still exits if the property is too short."
- REPLACE "Then I pointed the current desktop past the end of `_NET_WORKAREA`." WITH "I set the properties by hand to point past `_NET_WORKAREA`."
- REPLACE "I didn't test with a window manager that produces this state, because I don't know of one." WITH "xfwm4 4.18 didn't trigger this when I reduced the workspace count from 4 to 1."

### Reader

1. qubes-guid can exit when the current desktop index points beyond the work area data supplied by the window manager. The patch changes how it reads that data so it can keep the previous work area when an entry is missing.

2. Users lose all visible windows belonging to the affected qube when the X server rejects the read. The author knows of no window manager that produces this state, so it's unclear who encounters it in practice.

3. `update_work_area()` reads from offset zero through the current desktop's entry, then selects that entry. A short property goes through the existing invalid-property handling.

4. This avoids the invalid offset without weakening the global X error handler. Ignoring BadValue globally would mask unrelated errors and still leave the failed read fatal.

5. I'd check three things:
   - Can the two properties become inconsistent during a normal desktop change?
   - Does qubes-guid still exit at startup if the entry is missing? The author sounds unsure.
   - Is the requested read length bounded, and does the code select the correct entry on desktops other than the first?

6. I skimmed only the disclosure sentence:
   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.

7. Yes. I'd want to see how the inconsistent state was produced, whether the test covered startup, and whether normal desktop switching still updates the work area correctly.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-196-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a small fix to how xside reads the `_NET_WORKAREA` X11 property. The title suggests the read currently starts at the wrong offset.

2. Not stated.

3. It reads `_NET_WORKAREA` from the beginning of the property.

4. Not stated.

5. What offset does xside use today? What visible problem does that cause? Does the fix select the correct work area when there are multiple virtual desktops?

6. None. The title is the only text.

7. Yes, if available. I'd want to see the affected desktop configuration and the behavior before and after the fix. No such section is visible.
