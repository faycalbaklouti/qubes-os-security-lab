# Responses to council round 3 (prose), RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239

Author: Claude Opus 5.5. Critic and reader: GPT 6.3 Astra. RESULT: clean.

- Title: took the cut ("when the DNS lookup fails").
- Body: took all 8 cuts.
- Restored one required fact a cut removed: the cut turned "I tested this on bare-metal Qubes OS 4.3.2:" into "On bare-metal Qubes OS 4.3.2,", which dropped "what was shown" from the security grounds (style-check FAIL security-grounds). Now "Tests on bare-metal Qubes OS 4.3.2 showed that main ...". No other wording changed.
- Reader answer 6: deleted "I posted my Qubes OS 4.3.2 test results there." Kept "A failed lookup, including a timeout in the normal setup, skips the `drop dsthost=` rule." and "The next `accept` lets the packet through.": together they are point 2, which palainp refers to as "the second point" in #244. The disclosure sentence stays.
- Reader answers 4 and 5 (why the gateway is the right DNS path, DNS recovery): those are questions for #244, palainp's PR; not added to the issue.
- After this round, only the pipeline's URL repoint (models_step.py) may change body.md.
