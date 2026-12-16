1. The openQA API can publish files from the server itself when it unpacks a repository archive containing symlinks. The fix restricts symlinks to the kind Arch repositories need and rejects archives containing any others.

2. An untrusted PR author may be able to expose files belonging to the openQA server after an authorized user requests a test run. The author demonstrated the file exposure on a test instance. Whether a PR author actually controls the archive in production remains an assumption.

3. The API extracts the archive into a temporary directory with `zipfile`, restores only symlinks to regular files in the same directory, and renames `repo/` into place. It rejects other symlinks before publishing anything.

4. Arch repositories need symlinks, so dropping them all would break existing builds. Checking the extracted tree after `unzip` can miss symlinks in directories the service cannot list. Using `zipfile` lets the API decide which links to create.

5. I'd ask whether the author confirmed archive control through the actual GitLab pipeline, which projects they checked, and whether any supported build relies on executable permissions or stored timestamps. I'd also want to see an Arch repository consumed successfully after publication.

6. I would have skimmed these sentences:

   > This code used `zipfile` until 500709b.

   > That commit switched to `unzip` because `zipfile` creates no symlinks.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.

7. Yes. I want to see which parts of the attack were demonstrated and which were inferred, and whether the regression check covers actual repository use rather than extraction alone.
