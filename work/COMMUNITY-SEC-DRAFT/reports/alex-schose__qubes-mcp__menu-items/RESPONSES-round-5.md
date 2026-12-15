# Responses to the arbiter round (round 5): EXP-U43-ver-qubes-mcp-menu-items-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra: ready. ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. anthropic/claude-fable-5-2: ready after the non-blocking changes.

## The arbiter's answer on the three open points of round 4

All three critics: settled as the text stands (the conditional copy of `default-menu-items`, the visible hub call, the proof page title and model lines). No change for those points.

## Changes made after the arbiter round

Three of Fable's points showed small overclaims, so I fixed them; round 6 checks only these changes.

1. "On stock Qubes only dom0 or a management qube sets this feature": in Qubes terms a management qube is the Salt disposable, which doesn't set features on other qubes. Fixed in the issue and on the proof page: "On stock Qubes only dom0 or a qube with Admin API access can set this feature, so that code trusts the value."
2. "A prototype build accepted an empty value or `.desktop` file names separated by spaces." read as an observation, but the runs show one accepted value. Fixed: "The rule in a prototype build allows an empty value or `.desktop` file names separated by spaces. That build refused both calls and still accepted `org.xfce.terminal.desktop`."
3. "the test showed no new file and no code execution": the runs record the hash, size and pixel of the one file; "no new file" comes from the code (same path in and out). Fixed: "dom0 recolours the file in place, at the same path, so it creates no file. The runs showed no code execution."
4. W7 and W9 (Fable): "I reproduced the recolouring on Qubes OS 4.3.2 with test PNGs."; "The new colour is the label colour of that qube."; "the icon directory" in both places.
5. W4 (Fable): the untested key now says why it matters: "..., so a path there should reach the same code."
6. Model line (Fable, Neon): Claude Fable 5.2 delivered a valid review in this round and is now in the review list of the issue and the proof page.

## Points not taken

- Neon: say in fold 1 that `ai-hub-w1` has the red label. The proof index lists the labels; the fold already shows the pixel change, so I left it.
- Neon: say that a default 1.2.0 install is affected. Paragraph 1 says the hub and every lead can set the feature, which holds for every install; I left it.
- Neon: W11 and W7 on two proof-page lines (the character rule and one pronoun). The rule line names the characters a reader checks against the prototype; the page has 0 failures.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
