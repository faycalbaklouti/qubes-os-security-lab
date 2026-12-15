# Round 9, part A: answers (00a-HIGH, 01-HIGH, 02-HIGH, 04-HIGH)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:50 to 23:00 UTC. All three critics answered. Gemini 4 Neon: ready. Gemini 4 Carbon: ready after the non-blocking changes. GPT 6.3 Astra: one blocking point.

## Blocking point (GPT 6.3 Astra)

| # | Point | Outcome |
|---|---|---|
| 1 | 02-HIGH: "A popup without any border", "A borderless popup" and "without a border" overstate what was shown; Trace 29 has `pixel(0,0)=0xffffff` and `red_border_pixels=0/1264`, and QSB-128 describes "a white border instead of a frame in its own color". | Fixed in all four places: "A popup without its colored border" (lead, two evidence rows) and "the content appears without the colored border" (how it works). The lead now reads "the stock GUI daemon painted none of the 1264 border pixels of a raised test popup in the qube's red label color" (Trace 29: `label_color=0xcc0000`, `red_border_pixels=0/1264`). The page doesn't claim that all 1264 pixels were white, because the trace samples only pixel (0,0). |

## Non-blocking points

- GPT, 01-HIGH, the question came after its examiners: now "Can the bounded decrement at the fixed offset 960 reach a useful field of another `kmalloc-1k` object? A [defensive assessment] examined this question first, and live reclaim measurements followed."
- GPT, 01-HIGH, "Its commit is `0cc679f494`": now "On the `stable-6.18` branch, commit `0cc679f494` backports it for 6.18.66-2." (`0cc679f` "Apply XSA-544 patches", then `7331747` "version 6.18.66-2", FACTS-round-9 section 3.)
- GPT, 02-HIGH, "the bug of QSB-128": now "the bug described in QSB-128".
- GPT, 04-HIGH, existing disposables belong under "What to do": moved there: "The fix, once installed, doesn't change named disposables created before it, as the [test of 14 December 2026] notes. For those, save the rules the same way, or set them again if they are already lost." The sentence in the pull-request section is gone.
- GPT, 04-HIGH, "in a repeatable way" repeats "reproduces": now "reproduces the same defect on stock code."
- Neon and Carbon, 02-HIGH, code font on `current` and the version: now "The current repository still had 4.3.18-1.fc41.", as on 01-HIGH.
- Neon, 02-HIGH, the features disable popups only with the value disabled: now "They are disabled when `gui-default-override-redirect` or, per qube, `gui-override-redirect` is set to disabled." (The value is written in words to keep the sentence to two identifiers.)
- Neon, 00a, the precondition read narrower than the lead: now "The attacker must already control a device-model stubdomain, such as that of `sys-net` or `sys-usb`." The old page: "A compromised Qubes OS 4.3.2 HVM device-model stubdomain (`sys-net-dm` or `sys-usb-dm`)".
- Carbon, 00a, "The qubes whose names end in `-dm`": now "The domains whose names end in `-dm` are the stubdomains."
- Neon and Carbon, 02-HIGH, "bundled several issues": now "bundled four fixes"; the next paragraph names the three sibling findings.
- Neon and Carbon, "guest": 01-HIGH "on the qube's side, 23 and 25"; 04-HIGH fold "`0` calls with `shell=True` that interpolate data from a qube".
- Carbon, 01-HIGH, "The bulletin covers the advisories of Xen": now "It covers those two Xen Security Advisories."
- Carbon, 01-HIGH, the 44-word list item: now "the running kernel, printed by the first line of the check, is older than the fixed release of its series: 7.3.7-2, 6.18.66-2 or 6.12.120-2". The tested kernel `6.18.64-1.qubes.fc41.x86_64` stays on the page in three other places.
- Carbon, 04-HIGH, enforcement is in the qube's net qube: now "The firewall is enforced outside the qube, in its net qube, which is `sys-firewall` by default." 05-MEDIUM and 07-MEDIUM say the same now.
- Carbon, 04-HIGH, what example A does: now "Its example A resets the rules and leaves only `drop`." (WORKAROUNDS section 4: `reset`, `add drop`, `del --rule-no 0`.)
- Neon, 00a, the 4 December package note out of order, and Carbon, 00a, three mentions of the later Xen updates: kept. The three places answer different questions (am I affected, the facts table, the dated history), and each is one sentence.
- Carbon, 02-HIGH, the line list in one code span: kept, because it is a code span of the old page and the build check keeps code spans.
- Carbon, 04-HIGH, "unnamed" disposables: kept. The page contrasts named disposables with unnamed, preloaded ones, as the issue and the pull request do.
- Carbon, 04-HIGH, the comment without a command in the preserved block: kept. Verbatim blocks stay byte for byte; the sentence after the block says that no command follows the comment.
- GPT and Carbon, stale context screenshot: round 10 gets new renders of the reviewed tree.
