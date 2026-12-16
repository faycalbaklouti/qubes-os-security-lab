1. The `--sha256` option lets a disposable send extra files into dom0. The title flags this as a low-priority security issue.

2. Users who fetch files into dom0 with `--sha256` can receive additional files they didn't request.

3. Not stated.

4. Not stated.

5. Can a compromised disposable supply arbitrary extra files while the requested file passes its hash check? Where do those files land, and can they overwrite existing files?

6. None. I read the whole title.

7. Yes. I'd want to see whether the extra files actually reach dom0 despite a successful hash check. No testing section is visible here.
