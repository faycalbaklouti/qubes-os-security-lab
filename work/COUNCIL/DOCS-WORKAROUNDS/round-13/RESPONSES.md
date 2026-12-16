# Round 13 (15 December 2026, 23:32 UTC): responses

## What happened in this round

The orchestrator allowed this round as the final one (`GRANT-ROUND-13`, 23:28 UTC). Since 23:00 UTC `council.py` runs one critic per round. GPT 6.3 Astra answered in 198 s with 2 blocking and 8 non-blocking points ("blocks submission"). The result is blocking: 1 valid critique, 2 blocking points. No further round runs, so the item is held for the orchestrator with these points.

The critic found the round-12 fixes resolved, with one exception: readers who come to 21.2 from section 8 still reach the step that notes the tunnel interface name too late (blocking point 1 below).

The answers and revisions were written by Claude Opus 5.5 (ai-gateway-anthropic route, writer gate of 23:28:28 UTC, rule of 15 December). `git diff --shortstat` against the round-13 input: page 8 insertions and 8 deletions, one changed paragraph line each; record unchanged. The page diff against the tracker base stays at 1747 insertions and 486 deletions, because each change replaces a paragraph line. No command block changed. `check.py`: all 85 original blocks unchanged and in their sections, 38 new blocks, no link target dropped, no anchor unresolved, 71 old inline strings gone, as before. `style-check`: 0 FAIL, 1 WARN (S6 on the `Models used:` line); the first draft of the 24.1 fix drew a W11 warning (three code names in one sentence), which is fixed. `render_md.py --check`: 0 errors, the same 8 heuristic warnings. Tables at 390 px: none scrolls sideways. The eight changed paragraphs were looked at in screenshots at 1280 and 390 px in light mode and at 1280 px in dark mode.

No critic has reviewed these fixes, because this was the last round.

## GPT 6.3 Astra

### Blocking

1. Section 8 with 21.2, the name of the tunnel interface. Accepted. Step 1 of section 8 disconnects the tunnel and its layer 1 shuts the VPN qube down, so a reader who came from section 8 met 21.2's "First, while the VPN qube runs with the tunnel connected, note ..." too late. Terminal 3 of section 8 now starts: "If you will use 21.2 for layer 2, first note the name of the tunnel interface, as `ip link` shows it now. Then disconnect the VPN the way you normally would." 21.2's Workaround now starts: "If you came from section 8, skip layer 1 here and go on with layer 2. You applied layer 1 there, and its Step 1 had you note the name of the tunnel interface. Otherwise, first note the kernel name of the tunnel interface, as `ip link` shows it in the VPN qube while the tunnel is connected. Layer 2 needs that name." Not tested: the undo run installed no VPN client or tunnel (record, "Not covered").

2. Section 11, indented rules. Accepted after checking the source. The qrexec policy parser strips each line before it parses it: `line = line.strip()` in `load_policy_file`, line 1624 of `qrexec/policy/parser.py` on `release4.3` (`205db68`) and in the installed `qubes-core-qrexec-dom0` 4.3.15 of a Qubes OS 4.3.2 test system (read-only check), and line 1630 on `main` (`af10573`). So an indented rule counts, and the two searches miss it, because they look for `qubes.Gpg` at the start of a line. The command blocks stay as they are; the first one comes from the old page. The text now says: "They find only rules at the very start of a line, and dom0 also applies a rule that is indented with spaces or tabs. If neither search prints a match or an error, neither found an unindented rule for `qubes.Gpg`." The list of what can still allow the service now names "an indented rule" too. The next paragraph already tells the reader to read the rules in order before ruling out access. The rewrite also drops the round-12 clause "and the old policy file printed nothing", which read as a claim instead of a condition. No other check on the page searches policy files with an anchor at the start of a line: the `qubes.InputKeyboard` search of section 14 has none.

### Non-blocking

1. 24.1, the two results. Fixed: "At the end of the workaround, its last command should print `0`, or `Failed to read` with exit status 2. Status 2 means that the entry doesn't exist. Check the status with `echo $?` right after the command. Any other error leaves the result inconclusive." The sentence says "its last command" instead of the command's name, to keep two code names in it (W11).
2. Section 2, the loop. Fixed: "The loop prints only the qubes whose own setting for popup windows is not empty." The loop's `[ -n "$v" ]` leaves an empty value out.
3. 18.3, writing the value down. Fixed. Before the removal, the Workaround now says: "Before you remove a feature, run `qvm-features <qube> <feature>` on its own in dom0 and write down what it prints, so that you can put it back. No output with exit status 1 means that the feature isn't set, and an empty line with status 0 means an empty value." The Undo now says "set the feature again with the value you wrote down, ..., with `''` for an empty value". This is the convention of sections 2, 18.2 and 23.2.
4. Section 8, the drop-in of section 9. Fixed. Step 2 of section 9 is optional and edits templates, so the sentence no longer sends every reader there: "It depends on the firewall service that section 9 describes. If you can edit templates, also apply Step 2 of section 9, which makes a stopped service fail closed."
5. The 23.2 screenshot given as context. Accepted. It was cut from a render made before the last 23.2 edit, so it shows "on the Fedora template", while the page says "in a qube based on the Fedora template". The page was rendered again after the round-13 fixes, and the delivered renders come from that render.
6. The round-12 decisions. Kept, as the critic asks; no change.
7. The structure, the folds and the record's lead. Kept, as the critic asks.
8. The mechanical checks and the disclosure lines. Kept. The S6 warning on the `Models used:` line stays, because the disclosure rule asks for one line. The record's lead warning reads the link target of "workarounds page" as code; the visible sentence names none.

### Choice

The page already follows the critic's choice: the per-qube file for an ordinary VPN app qube, the disposable template for a named disposable, the template's `/etc` directory with `custom-persist`, section 8's layer 1 and its Undo when the two sections are combined, the official Xen updates before historical drafts, and undo evidence kept apart from claims that a workaround prevents an attack. Nothing changed for it.

## State of the item

This was the last round allowed. Both blocking points are fixed on the page, as above, but not reviewed. The item is held for the orchestrator with these points in the lane's `SUMMARY.md` and `STATUS`. `page-delta-since-round13.diff` in the lane dir shows the 8 changed lines.
