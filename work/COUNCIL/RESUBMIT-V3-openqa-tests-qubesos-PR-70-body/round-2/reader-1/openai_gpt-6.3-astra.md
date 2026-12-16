1. The openQA API can publish files from its own server when it unpacks a pull request’s build archive. The patch changes how the API extracts and publishes archives, while preserving the symlinks Arch repositories need.

2. An untrusted pull request author who controls the archive can expose server files or move them out of their original directory. This affects openQA operators. An allow-listed user must request the run, but the author can push another commit after that review. Whether the author actually controls the archive in the three projects is inferred, not confirmed.

3. The API extracts the archive with `zipfile` into a temporary directory and renames `repo/` into place. It recreates only symlinks that name a regular file in the same directory. Other symlinks cause an HTTP 500 response without publication. Archived permissions and timestamps are lost.

4. Checking the tree after `unzip` can miss symlinks inside directories the service cannot list. The exception for same-directory symlinks preserves compatibility with Arch’s `repo-add`.

5. I’d want confirmation that a pull request author can control the archive the API actually receives. I’d also check whether any supported repositories need executable files, preserved timestamps or other symlink layouts.

6. I would have skimmed these sentences:

   > The API published symlinks to `/etc` and openQA's configuration files unchanged.

   > Modes now come from the service umask.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.

7. Yes. I’d want to see whether the test covered the path from a pull request through CI to publication, or started with a supplied archive. I’d also check which real repository the regression test used and whether its contents remained usable.
