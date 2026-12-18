# Page 24, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "This audit reports the bug upstream as a security issue: its pull request [QubesOS/qubes-core-agent-linux#714][pr714] has carried the tag...". The tag is this audit's own, not an upstream label (PLAN.md version 3); the sentence stays.
1. Rejected: DELETE "The attacker is root in a qube with IPv6 enabled.". This sentence names the attacker, the first of the four security grounds; the council's own instructions say the grounds are never cut.
2. Rejected: REPLACE "It is still worth fixing: users may believe a qube is restricted when its firewall silently lets traffic through.". The brief asks each page to say why it is still worth fixing.
3. Rejected: REPLACE "Tag of this audit". "PR tag" would hide that the tag is this audit's assessment.
4. Accepted: REPLACE "Allow-list rules, see [Workaround](#workaround)".
5. Accepted: REPLACE "The live `firewall.py` (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`) is identical to upstream `573c5c057134`. Its path is `/usr/lib/python3.14...".
6. Accepted: REPLACE "Both checks are safe in dom0. They list qubes with `ipv6` set and mark those with protocol `drop` rules as `CHECK`.".
7. Accepted: DELETE "The same day the bypass was shown end to end on bare-metal Qubes OS 4.3.2.".
8. Accepted: REPLACE "On 18 December 2026 this page corrected `[bug:low]` to `[sec:low]`.".
9. Accepted: REPLACE "The finding ID is `H12-03`. The original report is [`h12-net-fw-whonix`](../../verification/adversarial-review/third-pass/h12-net-fw-whon...".

## Reader

The reader restated the lead. Answer 5: the claim that the kernel lookup behind `meta l4proto` skips all extension headers comes from the linked live proof (its Not covered section), which also says only PadN was sent; the page says both. Permitted TCP traffic was not part of the live test (the client sent UDP and TCP:80 only), and the page now says exactly what was sent, so it makes no claim about permitted TCP. The `[Allow-list rules](#workaround)` link resolves: the heading "Workaround" has the slug `workaround`, and the old anchor `workaround-fix-and-verification` is kept as a second anchor on it (render `--check`: 0 errors).

Answer 6: the quoted sentences hold the audit's tag, the attacker's capability, the file identity, the withdrawn patch, the exact rules of the live table, the re-run, the control-flow result and scope, and the dated correction. They stay.

This was the last round (council cap 3); the page is the round-3 cut text with the rejected cuts above restored.
