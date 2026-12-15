1. The smallest fix is to stop `gzip`/`tar` from reading `scrypt` output until `scrypt` has exited 0. That means sending the output to a file that only we own, and handing it on only after `scrypt && …` succeeds. The diff does only that: one `tmp=$(mktemp)`, one changed `scrypt` line and one `rm "$tmp"` in each of step 6 and step 8 (+6/-2). Nothing else on the page changes.

2. The state lives in the shell commands that hand decrypted data to `gzip`/`tar`. That is step 6, `user/how-to-guides/backup-emergency-restore-v4.rst` line 146, and the step 8 loop, line 200. These are the only two places in the diff that schedule "decrypt, then extract". There is one decrypt per part, so no part is decrypted twice. `find … | while read` appears once on main and once on head, and `scrypt dec` 3 times on main and 3 on head (lines 105, 146, 200). Each step creates its own temporary file (lines 144/197) and removes it (lines 149/203). That pair is repeated once per step, but the steps are separate console blocks that readers run on their own, so it isn't duplicated logic.

3. There's no shell helper or fixture to reuse in a docs repository. I ran `git grep -n "mktemp"`, `git grep -n "scrypt dec"` and `git grep -n 'tmp=' -- '*.rst'` on the tree. `mktemp` appears only in the two new lines. The pattern already on the page is step 3 (line 105): `scrypt dec -P <in> <out> && <use out>`. The new lines use that same form. The model outside the repository is `qvm-backup-restore` `_verify_and_decrypt()` (qubes-core-admin-client `9bd168a0`, `restore.py` 1212-1256): decrypt to a file, stop if `scrypt` fails, `cat` to tar. The patch copies that shape. No existing code does part of this that the patch re-implements.

4. I'd delete no hunk and no branch, and there are no repository tests. Every line has a job:
   - `mktemp` gives a name the backup's outer tar can't have planted (`symlink-tests.out` and `step6-link-test.out` show the fixed-name forms being exploited).
   - The quotes on `"$tmp"` matter: if `mktemp` fails, they make `scrypt` fail instead of writing to stdout (`mktemp-fails.out`).
   - `&&` keeps unverified data away from `gzip`/`tar`. The `|| break` existed before and now also covers a failed `cat`.
   - `rm` removes the decrypted data on both success and failure.

   The only removal-only option is to share one temporary file across steps 6 to 8: drop step 6's `rm` and step 8's `mktemp`, saving 2 lines. It isn't worth it. It ties step 8 to state left by step 6, leaves decrypted `qubes.xml` data in `/tmp` during step 7, and makes step 8 fail outright for a reader who starts there. No guard here exists only to guard: the earlier counter, brace group and subshell of the PR head are gone. I checked the parse of `a | scrypt … "$tmp" && gzip -d < "$tmp" | tar` and `… && cat "$tmp" || break` in dash and bash with a stand-in for `scrypt`. Both group as intended, and the temporary file is gone afterwards.

5. Behaviour beyond the bug:
   - Step 8 now needs space in `/tmp` for one decrypted part (about 100 MiB).
   - When a later part fails, the earlier verified parts are already extracted, which leaves a shortened image with no changed bytes. Before the change, the image held changed data.
   - A modified `qubes.xml` part now gives exit 1 and no file, where the old pipeline often wrote the changed file and exited 0.

   No prose, defaults, headings or other steps change. The "If this pipeline fails" notes are still accurate. The page has no tests.

BLOCKING: none

NON-BLOCKING:
- Commit body, "Step 8 now stores one of them at a time" | Step 6 stores its one part the same way. Leave it as is, or write "Each step now stores one decrypted part at a time." Optional, it's not wrong.
- An interrupt (Ctrl-C) during step 8 leaves the decrypted part in `/tmp` | Change nothing. Adding a `trap` would be new code. The PR text can mention it in one clause if the prose step wants to.

CHOICE: n/a
VERDICT: ship
