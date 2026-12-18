1. This is a guide to the original Qubes security audit notes and the advisories that supersede them. It shows which findings survived review, which were downgraded or refuted, and where to find the supporting evidence.

2. Readers relying on the original notes could mistake outdated severity ratings and refuted claims for current findings. They could also mistake the older Xen audit for an all-clear despite the retraction of its coverage claim.

3. The README directs readers to the current advisories, maps each first-pass note to its replacement, and summarizes the review corrections.

4. Keeping the original notes lets readers trace how the findings changed during review without losing the historical record.

5. I'd check that every link resolves and that the summaries agree with the current advisories. In particular, the Split-GPG row says two findings remain in the threat model, but both links point outside it. The GUI agent row says MEDIUM, while the linked filename says LOW. Are these intermediate review decisions or the final classifications?

6. I would have skimmed these sentences:
   - “The notes use labels like `F1` and `M2`; the advisories use plain titles.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. No. There is no “Testing and verification” section on this page. I'd follow the linked advisories and review records to check the classifications instead.
