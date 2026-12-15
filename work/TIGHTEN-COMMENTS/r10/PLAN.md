# PLAN r10: our test-result comment 7676363623 on mirage/qubes-mirage-firewall#243

The fold and link decision is in PLAN-shared.md: option C, a two-row table taken from 243.md (one row per protocol,
DNS answered on both builds as the control), no fold, links to 243.md and README.md. "I'll close #242" becomes "I
closed #242" (closed, not merged, 13 Dec 16:56:01 UTC per the GitHub API).

Writer: Claude Opus 5.5 (this lane's session after its fallback from Claude Fable 5.2 at about 17:15 UTC on 14 Dec). Round 1 runs with --author anthropic/claude-opus-5-5, so the critics are GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.

## Claims
| # | Sentence (short) | Where |
|---|---|---|
| 1 | fixes point 1 of #238 in my test; with the udp (or tcp) specialtarget=dns rule and drop, only DNS to the Qubes DNS addresses on port 53 leaves; main forwards to any address and port | 243.md first paragraph and table |
| 2 | the two table rows | 243.md table rows 1-2 and 4-5 |
| 3 | bare-metal Qubes OS 4.3.2; Fedora 44 client; netvm without uplink records every frame the firewall sends | README.md "Where it ran" and the responder paragraph |
| 4 | default rules, a live rule change, rules with ports, ICMP, dsthost= or DNS without proto= gave the same results on both builds | 243.md "Must keep working" |
| 5 | image matches the PR's qubes-firewall.sha256; conflicts with main only in that file since #241; local merge gave the same results | README.md "What was built" and "Both PRs together on current main" |
| 6 | I closed #242 in favour of this PR | GitHub: mirage/qubes-mirage-firewall#242 closed 2026-12-13T16:56:01Z, not merged, with our closing comment |

## Model record for the last line
Tests and the posted comment: lane MV2-T, Claude Opus 5.5. The judge JQ-MV2-T split one sentence and moved another;
both are rewritten or dropped here. This text: Claude Opus 5.5, with wording adopted from Claude Fable 5.2's critiques in rounds 1 and 2 (RESPONSES-round-1.md, RESPONSES-round-2.md and round-4/anthropic_claude-fable-5-2.md: the firewall sentence, the build sentence, the netvm sentence and the DNS-query sentence), so the closing line names Claude Fable 5.2 as a co-writer of the text (record updated after round 4).
