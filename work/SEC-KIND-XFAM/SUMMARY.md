# SEC-KIND-XFAM summary

Result: of the 41 bug-to-sec retitles that SEC-KIND-SWEEP-20261214 queued (all except the #11350 group), 27 are confirmed as sec, 8 stay bug and 6 need more evidence. None of the 20 spot-checked items that the sweep kept as bug should be sec. Details per item, with reasons and evidence links, are in VERDICTS.md.

## Where this review disagrees with the sweep

- Stay bug (8): Kicksecure/tor-control-panel#6 and #7 (the user can already send the same `SETCONF` to Tor), QubesOS/qubes-core-admin#1021 (write access comes from dom0's own assignment without `--ro`), QubesOS/qubes-core-admin-addon-whonix#32, QubesOS/qubes-gui-daemon#201, Whonix/qubes-whonix#10 and #11, palainp/qubes-mirage-dnshole#12. Each row in VERDICTS.md gives the reason.
- Need evidence (6): QubesOS/qubes-core-agent-linux#711, QubesOS/qubes-issues#11376, Whonix/Whonix-Installer#4 and #5, and QubesOS/qubes-antievilmaid#49 with QubesOS/qubes-issues#11382. The AEM pair moved after the council's arbiter round: the run shows an attacker who relabels the user's AEM stick, which AEM's README already calls "game over", and it ran in a Fedora VM, not a dom0 boot. A sec claim needs a run where the attacker has the laptop but not the stick.
- Lower priority than the sweep (5): QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-issues#11358 (paranoid-mode restore only), QubesOS/qubes-builder-gentoo#15 and QubesOS/qubes-issues#11386 (no Gentoo template is published for R4.3), mirage/qubes-mirage-firewall#239 (needs a `drop dsthost=` rule and a failed lookup).
- Texts: the sweep's insertion texts overclaimed on several items (onion-grater "list or delete their onions", preloads called opt-in, network attackers for `install.sh`, ICMP on #714, wrong tag versions on qubes-gentoo#41, "refuses them" on split-ssh). Every confirmed item gets a new first paragraph scoped to what was shown, plus exact replacements of the lines it would contradict (VERDICTS.md, second table).

## For the judge

- final/ holds 27 manifests: 23 to apply now (`"apply": true`), 2 held (QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-issues#11358, `hold_until`: the tracker fix of the #543 proof README comes first), and 2 for the record only (QubesOS/qubes-issues#11391 and QubesOS/qubes-builderv2#273, already resolved by fepitre's b462830d). Each manifest names the sweep queue item it supersedes.
- Do not apply the sweep's items for the 14 items that stay bug or need evidence.
- The new paragraph opens each body (D4.1). Re-read each live body right before the PATCH and stop on any mismatch.
- REWORK.md lists what the 48-hour rework still has to do (Models used line, headings, lab names inside traces, repetition, two tracker README fixes).
- Nothing new to publish from this lane: no proof-for-publish folders.

## Submission council

Item SEC-KIND-XFAM-grounds, five rounds (records in council/ here and in COUNCIL/SEC-KIND-XFAM-grounds/ on the lab host). Rounds 1 to 4 ended blocking (35, 17, 12 and 23 blocking points); round 5 was the arbiter round, which the council skill prescribes after round four. In round 5, GPT blocked on 6 points and Neon on 3, Carbon found the texts ready after non-blocking changes, and Fable returned no critique. Every round-5 point is answered in council/RESPONSES-round-5.md and followed as decided there: grounds first in every body, no look-ahead frames, five title prefixes dropped, #543 and #11358 held, the AEM pair withdrawn, real leaks removed from QubesOS/qubes-issues#11372. The final texts (council/TEXTS-final.md) differ from the round-5 texts only by those changes. The last round is therefore an arbiter round, not a clean one; if the judge's checklist needs a clean round, it has to run one more round on TEXTS-final.md before applying.

Checker (`style_check.py`, before and after each edit, council/check-report.json): no edit adds a FAIL class, `security-grounds` passes on all 25 edits, and the only WARN on new text is `lead` on arkenoi/qubes-win-idd-driver#10 and #11 (the qube name in backticks). spaCy isn't installed on aws2, so the checker's linguistic detectors didn't run; the new sentences were checked by hand.

## Which model did which part

| part | model |
|---|---|
| The sweep under review (verdicts and insertion texts) | openai/gpt-6.3-astra (120 assistant messages) with ai-gateway/gemini/gemini-4-neon as refusal fallback (215), from the sweep's transcripts |
| This review: verdicts, evidence reading, spot-check, texts, manifests, VERDICTS.md, REWORK.md, this summary | anthropic/claude-opus-5-5, every assistant message of this lane (161 at the last count), no fallback model |
| Council critics | round 1: GPT 6.3 Astra, Gemini 4 Neon, Fable 5.2; round 2: Gemini 4 Neon, Fable 5.2, Gemini 4 Carbon (GPT failed); round 3 and 4: GPT 6.3 Astra, Gemini 4 Neon, Fable 5.2; round 5: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (Fable gave no critique) |
| Patches | none written in this lane |

The verdicts are Anthropic's, so the check is independent of the sweep's OpenAI and Google families. GPT and Neon took part only as council critics of the wording. One verdict changed after a critic's point: GPT's round-5 remark on AEM's threat model, which this lane checked against the AEM README and the Qubes AEM page before moving the pair to needs evidence.

## Follow-ups (not done here)

- The two tracker README fixes and the permalink update in REWORK.md.
- QubesOS/qvm-create-windows-qube#102: `install.sh` imports `maintainers.asc` from the clone it verifies, so the new `HEAD` check still trusts keys the repository supplies (code question for an implementation lane).
- QubesOS/qubes-antievilmaid#49 and QubesOS/qubes-issues#11382: the run inside AEM's threat model described in VERDICTS.md.
- QubesOS/qubes-issues#11371 is the spot-check item closest to the line: it would be sec:low with a live call from sys-gui allowed by admin-local-rwx.
