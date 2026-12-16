1. This documents a bug in disposable preloading and explains why the proposed fix was rejected. The fix worked in the original test but defeated preloading on some other templates.

2. Users who change a disposable template’s features or `default_dispvm` while a disposable is already waiting can get a disposable with the old settings on their next request. The test confirmed the stale values, but did not show a call going through the old `default_dispvm`.

3. The rejected patch compares almost all features, checks the `default_dispvm` a new disposable would inherit, and refreshes waiting disposables after feature changes. No replacement fix is proposed for merging.

4. The existing checks miss most features and explicitly skip `default_dispvm`. Comparing everything seemed to close those gaps, but Whonix and the application menu tool legitimately give disposables features that differ from their templates. A narrower comparison could avoid discarding those disposables unnecessarily.

5. Before merging a fix, I’d want separate tests for each kind of change, a stock baseline with the template unchanged, and evidence that Whonix and application menu defaults still allow reuse. For the tracker entry itself, I’d check that the linked working data supports the rejection, since the second run’s raw log is unavailable.

6. I would have skimmed these sentences:

   > Here `other-dvm` replaces the second template's lab name in the raw log.

   > On `main` (`d6f47cb4`), 70 unit tests passed.

   > On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped.

   > The counts include tests for another finding fixed then.

   > Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).

   > The log lists the files and their hashes.

   > One file and part of the log cover the [`qubes.FeaturesRequest` limit][fr] tested alongside this finding.

   > Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.

7. There’s no “Testing and verification” fold in the rendered text. I’d open one if it contained the evidence for rejecting the patch. The visible table already explains the original bug and why the first test made the patch look successful.
