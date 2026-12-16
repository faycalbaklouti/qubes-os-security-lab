1. A compromised Split Browser disposable can leave bookmarks that open privileged browser pages or local files when the user selects them in a fresh disposable. In the optional UTF-8 mode, a misleading bookmark title can also make the chooser display a different address from the one it opens. Neither finding demonstrated a security impact.

2. Split Browser 0.17.5 users can unknowingly select a planted bookmark that Firefox opens with browser privileges. The local files belong to the fresh disposable. Users who enable UTF-8 mode can also be misled about the destination of a bookmark. The default ASCII mode prevents the tested title characters from entering new bookmarks.

3. The prototype opens bookmarks with a null principal, restricts bookmark and login requests to HTTP and HTTPS, and replaces control characters and bidirectional marks with underscores in UTF-8 mode. Wide spaces can still mislead the chooser. The patch is experimental and hasn't been submitted upstream.

4. The null principal prevented the tested privileged and local addresses from loading even without changes to the persistent qube. Restricting accepted addresses also prevents those bookmarks from being saved. The text doesn't explain why the additional restriction on login requests is necessary or why losing legitimate non-web bookmarks is preferable.

5. I'd check whether the null principal alone is sufficient, whether existing non-web bookmarks should remain usable, and whether ordinary HTTPS bookmarks actually load with the patch. I'd also want the remaining wide-space problem addressed and the ASCII login regression check completed before treating the prototype as a finished fix.

6. I skimmed these sentences:

   > KSM can change timing and memory use, but not which principal a page loads with.

   > SHA-256 hashes were identical in both runs.

   > The other two sections only checked this tracker's own records.

   > The logs name qubes by role.

   > The persistent qube is `persist`, or `persist2` in one stopped run.

   > Each disposable template is named after its system, such as `fedora-dvm`.

   > Each disposable of the first run is named after the log in which it first appears, such as `disp-gap-stock-utf8`.

   > In both restart logs, `-1` sent the requests and `-2` was the fresh disposable where the bookmarks were picked.

   > The second run's disposables are named after its arms, such as `disp-arm1b`.

   > Test entries keep labels such as `U53-A1`, which tie the logs and tab dumps together.

   > Each command starts with the qube's role and a dollar sign, such as `persist$`.

   > The setup and swap logs show output only.

7. There is no collapsed section titled “Testing and verification.” I'd open the first-run results and regression checks to distinguish what was tested through the actual bookmark chooser from what was sent directly to the browser. The visible tables already give me enough to understand the findings.
