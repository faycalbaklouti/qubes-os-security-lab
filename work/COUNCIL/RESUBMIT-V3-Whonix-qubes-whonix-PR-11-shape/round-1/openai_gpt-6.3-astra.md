BLOCKING: none

NON-BLOCKING:
- The smallest fix is to check both opens of each home config file, reject final symlinks, FIFOs and files owned by another account, and defer truncation until validation succeeds. | Keep the diff. It does only that.
- `replace_ip()` owns the rewrite decision at `usr/lib/qubes-whonix/replace-ips:288`. `open_config_file()` owns path selection at lines 185–188, open flags at 189–192, descriptor validation at 194–199 and truncation at 200–201. | Keep both callers at lines 270 and 291. Each opens a separate descriptor that needs validation. Neither duplicates the policy.
- I searched the base repository for `O_NOFOLLOW`, `O_NONBLOCK`, `os.open`, `fstat`, `ftruncate`, `S_ISREG`, `st_uid`, custom openers and test fixtures. | No existing safe opener or fixture covers this. Keep the existing `SEARCH_AND_REPLACE_FILE_LIST` at lines 80–103 and the existing error handlers at lines 273 and 299.
- No hunk, branch or test warrants deletion. The external checks measure file contents, service completion and descriptor counts. | None merely exercises a guard. The patch adds or changes no repository tests.
- Final symlinks to the user's own files are also skipped. Symlinked parent directories still work for files owned by that user. Missing home files cannot be recreated between reading and writing. | These are consequences of the chosen file policy. IP replacement operators, defaults and non-home behavior remain unchanged.
- `evidence-all.md:33` claims the reverted service was stuck in `activating`, but lines 230–236 show a boot wait timeout followed by a failed service-state query. | Remove the unobserved service state from the revert row. Keep the confirmed file rewrite and timeout.

CHOICE: n/a

VERDICT: ship
