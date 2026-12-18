1. qubesd spends about 0.1 seconds per start rediscovering Python entry points. The change shares a cache across callers, reducing metadata scans from 20 to four. Newly installed VM classes, device classes and pool drivers will require a daemon restart.

2. Everyone starting qubesd pays for repeated metadata scans, regardless of how many qubes they have.

3. It caches each entry point group for the lifetime of the process. Callers share the results, and `get_entry_point_one()` selects entries by name.

4. Several callers need the same groups. Caching individual names still requires a full scan for each previously unseen name. The restart requirement already applies to extensions and Admin API methods.

5. I'd check whether installing or updating a third-party driver leaves it unavailable until a manual restart, and whether any supported workflow relies on immediate discovery. I'd also check that duplicate and missing names behave as before, and that the measured startup improvement holds on real hardware.

6. I skimmed the breakdown of the 20 reads and the disclosure:

   > Importing qubes.api.admin takes ten reads to build the Admin API method lists.

   > One builds the AdminExtension handler list and one loads the extensions.

   > get_entry_point_one() accounts for eight more, one per new class, pool driver or device bus name.

   > Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests; GPT 6.3 Astra reviewed the plan and the shape of the tree and cut this text; nothing was checked by hand.

7. Yes. The scan count explains the mechanism, but I'd want to see how much faster the whole daemon starts, how much the timings vary, and whether the tests cover the new restart requirement.
