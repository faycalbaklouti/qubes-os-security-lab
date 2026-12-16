1. A preloaded disposable can retain settings that an administrator has since changed on its template. The proposed patch fixed the example tested, but it also discarded valid preloaded disposables in common configurations, so the fix was rejected.

2. Users who request a disposable after an administrator changes its template can get the old service features or `default_dispvm` value. Only disposables already waiting when the change occurs are affected.

3. The rejected patch compares all features except those used to manage preloading, checks the expected `default_dispvm` value, and refreshes waiting disposables after feature changes. No replacement fix is proposed for merging.

4. The existing checks overlook most features and explicitly skip `default_dispvm`. Comparing all features proved too broad because Whonix and the application menu tool legitimately give disposables features that differ from their template.

5. Before merging the report, I'd ask whether changing either setting alone reproduces the problem, since the opening claims both cases but the test changed them together. Before accepting a fix, I'd want evidence that unchanged Whonix and application menu configurations still reuse waiting disposables.

6. I would have skimmed or skipped these sentences:

   - “An earlier stock run gave the same result ([`logs/f2-before.log`](logs/f2-before.log)).”
   - “A qubesd restart on the shared host caused a connection error in its last step.”
   - “On `main` (`d6f47cb4`), 70 unit tests passed.”
   - “On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped.”
   - “These counts include tests for another fix in the same run.”
   - “Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).”
   - “One file and part of the log cover the [`qubes.FeaturesRequest` limit][fr] tested alongside this finding.”
   - “Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.”

7. There is no collapsed “Testing and verification” section in the rendered text. I would open one to inspect the evidence for rejecting the patch. The results table already makes the original problem clear.
