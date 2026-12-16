1. A compromised disposable can leave bookmarks that open privileged browser pages or local files when the user selects them in a fresh disposable. In the optional UTF-8 mode, a misleading bookmark title can also make the chooser display a different address from the one it opens. The README documents both behaviors and tests a prototype fix.

2. Split Browser 0.17.5 users can unknowingly open browser settings or files belonging to a fresh disposable by selecting a planted bookmark. Users who enable UTF-8 can also be misled about the destination. The tests showed no script execution, access to another qube's files or credential theft.

3. The prototype opens bookmarks with a null principal, restricts bookmark and login requests to HTTP and HTTPS, and replaces control characters and bidi marks with `_` in UTF-8 mode. It leaves the wide-space spoofing case unresolved. The patch hasn't been submitted upstream.

4. The null principal prevents the tested privileged and local addresses from loading, even when the persistent qube still runs the original software. Restricting accepted addresses also prevents new non-web bookmarks from being saved, at the cost of rejecting legitimate ones. The text doesn't explain why both restrictions are necessary for a finished fix.

5. I'd ask whether the blanket statement “No security impact was shown” is meant to cover the demonstrated chooser deception as well as the privileged page loads. I'd also check whether the chooser can keep the real address visible regardless of title width, whether HTTPS pages actually load with the patch, and whether restricting login requests is necessary. The sentence “Split Browser saves it without asking” needs a clear antecedent, and there's an empty bullet under “Not tested.”

6. I would have skimmed these sentences:

   > KSM can change timing and memory use, but not which principal a page loads with.

   > The first run also used it to select tabs for screenshots, to print the PDF and to wait for the browser window.

   > These four scripts are in [`marionette-snippets.md`](harness/marionette-snippets.md).

   > The files under test had these SHA-256 hashes in both runs.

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

7. There is no collapsed section titled “Testing and verification.” The visible tables already tell me what worked and what didn't. I'd open the UTF-8 results to check the difference between what the chooser displayed and what actually opened, and the first Firefox run to distinguish results obtained through the chooser from addresses sent directly to the browser.
