1. The screenshots show how planted bookmarks can mislead someone choosing a page to open in a disposable qube. They also show which misleading entries a prototype patch fixes and which it leaves intact.

2. Users of the 0.17.5 bookmark chooser can see a fake or reversed address and open a different destination than they expect. A planted `about:config` bookmark also opens without the usual warning.

3. The prototype replaces carriage returns and directional overrides with `_`, exposing the beginning of the real address. The wide-space entry still displays a fake address.

4. Replacing those characters makes the real address visible again. Why the patch leaves the wide-space case unresolved is not stated.

5. Who can plant these bookmarks? Is the remaining spoof intentional scope, and does the patch address the missing `about:config` warning? Did the login check ultimately pass?

6. I would have skimmed these two sentences:

   > The only edits cover the persistent qube’s and disposables’ names in window title bars and the disposable’s name in the copy prompt’s Source field.

   > The script had stopped waiting for the "Log into" chooser of the login check, and this later screenshot shows that chooser open behind the prompt.

7. Yes. I'd look for the test conditions, the remaining limitations and the login check result. The screenshots alone don't establish those, and there's no “Testing and verification” section visible in this excerpt.
