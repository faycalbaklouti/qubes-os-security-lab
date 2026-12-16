1. This documents a bug where preloaded disposables retain settings their template no longer has. The proposed patch fixed the example but broke preloading for some templates, so the finding remains in the tracker.

2. Users who change a disposable template's features or `default_dispvm` while preloading is enabled can get a disposable with the old settings. Only disposables already waiting are affected. The change originates in dom0.

3. The rejected patch compares all features except those used to track preloading, checks the expected `default_dispvm`, and refreshes waiting disposables after feature changes. No fix is being proposed for merge.

4. The existing checks overlook most features and explicitly skip `default_dispvm`. Comparing everything proved too broad because Whonix and the application menu tool legitimately give disposables features their templates lack.

5. I'd check whether changing a feature alone and changing `default_dispvm` alone each reproduce the problem. I'd also check the verdict record for the two regressions, since the raw log is unavailable. Before accepting a narrower fix, I'd want evidence that unchanged Whonix and application menu configurations still reuse waiting disposables.

6. I would have skimmed these sentences:

   - “It was confirmed on bare metal on 12 December 2026.”
   - “Here `other-dvm` replaces the second template's lab name in the raw log.”
   - “An earlier run with the stock files gave the same result ([`logs/f2-before.log`](logs/f2-before.log)).”
   - “On `main` (`d6f47cb4`), 70 unit tests passed.”
   - “On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped.”
   - “The counts include tests for another finding fixed in the same run.”
   - “Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).”
   - “The log lists the files and their hashes.”
   - “One of the files belongs to another finding tested in the same window, the [`qubes.FeaturesRequest` limit][fr], whose lines are in the same log.”
   - “The same `rpm -V` output appeared before and after the run.”
   - “The KVM host had KSM on for the second run.”
   - “No result here depends on timing or memory accounting.”
   - “Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.”
   - “Models used: finding, bare-metal runs and patch by Claude Fable 5.2.”
   - “Second run and review by Gemini 4 Carbon.”
   - “Text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in this rendering. The results and traces are already visible. I'd open the linked verdict record instead, because the regression evidence is what determines whether the patch should stay rejected.
