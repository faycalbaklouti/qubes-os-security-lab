# Responses to the arbiter round (round 5): EXP-U43-ver-qubes-mcp-policy-oracles-issue

Writer: Claude Opus 5.5, revising Claude Fable 5.2's text. Arbiter round result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-carbon: ready. anthropic/claude-fable-5-2 returned no review (failed) and isn't counted.

## The arbiter's answer on the four open points of round 4

All three valid critics: all four points are settled as the text stands (the four failing tests, the second prototype's scope, the model lines and the check file, and the qube tagged `anon-vm`). No change for those points.

## Changes made after the arbiter round

These came from the non-blocking points of the three critics. They fix precision; none changes a claim.

1. The `qubes.Filecopy` precedent was overbroad (Neon): that rule sits below the target denies, so it doesn't answer alike for every target. Fixed: "The rulebook's `qubes.Filecopy` rule already treats a missing name like an existing qube outside AI space, so that its ask reveals no qube names." That is what its comment says (lines 610-611).
2. The link on "dom0" spanned lines 621-623 (Neon, Carbon). Fixed: "It allows the hub `qubes.GetDate` [only to `@default` and dom0](…#L621-L623)."
3. The cost of each service (Neon, Carbon). Fixed: "The prototype isn't a finished fix, and each service has its own cost. For the date service, the prototype denies it to qubes tagged `anon-vm` with a rule for `@tag:anon-vm` … For the notification service, the prototype reverses the 1.1.0 rule …". The three A0 denies stay stated for both.
4. The question (Astra). Fixed: "Which behaviour do you want for each service?"
5. D0 wording (Neon, Carbon): "even for qubes the rulebook hides from it"; "Two Qubes services that run in dom0 answer a call for a missing name with exit 0. For an existing qube that the rulebook refuses, the call exits 126."; "the hub's services"; "the rules that allow these calls"; "`personal` was a qube outside AI space."; "The table gives the exit code of every call:"; "I see two ways to settle this."; "You could also settle the two services separately."
6. Proof page (Neon, Carbon, Astra): the test-failure bullets are merged, one per test, and the first says the offline run used the second prototype's rules without its unrelated Whonix lines (as the check file records). The repeated `@dispvm:<name>` bullet is gone. The deny attribution is exact: stopped and held qubes meet lines 65 and 73, a hidden qube meets line 76 for the hub and line 601 for AI space, and dom0 as a target from AI space meets line 398. "For these two services, the first prototype changed only the date rule for AI space."
7. Proof index (Neon, Carbon, Astra): "the first prototype with its name-probe rule change replaced by the rule shape described on the name-probes page"; the package list has `qubes-core-admin-addon-whonix 4.3.7-1`; "repeated the checks after each install. Each page lists the targets used in each run."

## Points not taken

- Carbon's and Neon's W11/S11 notes on proof-page lines with several code spans: the identifiers there are rule lines and file names that a reader checks against the rulebook; the page has 0 failures.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page and index: 0 failures.

The text changed after the clean arbiter round, so round 6 checks only these changes; the judge posts the round-6 artifact.
