BLOCKING: none

NON-BLOCKING:
- Commit body, sentence 1 (T1, T6): `Steps 6 and 8 pipe "scrypt dec" into "gzip -d | tar -xv".` only restates the code. The problem doesn't appear until sentence 2. DOCS.md §7 ("user facing material at the head") and PRS.md §3 both say the body should give the why. | Start with the effect: `Steps 6 and 8 extract the data of a backup part before scrypt has verified it.` Then keep the current sentence 2 (`scrypt checks a part only after writing out all of its data, ...`) and fold the pipe into it: `..., so the pipe into gzip and tar extracts the data of a modified part before scrypt reports the error.`
- `Step 8 still keeps one decrypted part on disk at a time.` (T7, accuracy) is wrong because of "still". The page's step 8 keeps no decrypted part on disk today, since it pipes. Before ef940956 it kept all of them. DOCS.md §7 says "This is not true" gets corrected (#1765). | `Step 8 keeps only one decrypted part on disk at a time, so most of the space ef940956 saved stays saved.` Also move the `ef940956 introduced the pipe ...` sentence from paragraph 1 to this spot, because this is the sentence that answers it.
- `pass the file on` (W1, vague object): the reader has to work out where the file goes. | `pass it to gzip and tar only if scrypt succeeded, as qvm-backup-restore does.`
- The commit body never says who can modify a backup. PRS.md §6 says Qubes commits name "who controls the input" in one sentence, and half the security-relevant PRs give it only in the commit message. The PR text will cover this, but the commit is what stays in history. | Add one clause after the effect sentence: `Whoever can modify the backup file can get their data into qubes.xml or private.img this way.`
- The bare hash `ef940956` doesn't explain itself once it's in the log. | `ef940956 ("Emergency restore v4: Don't store decrypted chunks as files")`. Drop this if the line gets too long, because the bare hash is acceptable.

CHOICE: E, with three commands per step. Reasons for E over D:
- **What gets extracted is what was verified.** E extracts exactly the bytes scrypt verified. That's the order `qvm-backup-restore` uses: `_verify_and_decrypt()` unlinks the output on failure, then `cat filename` goes into tar (restore.py 1212-1256 and 603-613 at `9bd168a0`). D verifies one read of the `.enc` file and extracts from a second read, so it's only safe if the file doesn't change between the two runs.
- **D doubles the time.** Key derivation takes 5.1 s per run whatever the part's size (`timing.out`), so D adds about 85 minutes per 100 GiB. E adds about 0.4 s per part.
- **D repeats the passphrase pipe** in the loop line. That works against the "saves a lot of disk space and typing" goal of ef940956 (qubes-doc#1052). E's costs are small: at most one 100 MiB part in `/tmp` and two short commands.

Three commands per step is the smallest form that keeps E's properties:
- **`mktemp` is needed.** Any fixed name, whether next to the parts or in the current directory, can be planted as a symlink by an extra outer-tar member (`symlink-tests.out`). `mktemp` is the only plain command that creates a fresh name the backup can't predict.
- **`rm "$tmp"` must be its own command.** Unverified plaintext must not stay behind after a failure either (round 1, GPT B1). Appending `; rm "$tmp"` to the pipeline line saves no command and hides the cleanup in a longer line.
- **Each step needs its own file.** A single file created once for steps 6 and 8 would break "repeat steps 7, 8, and 9 for each additional qube", because the file would already be gone on the second step 8.

What I checked: `style-check --kind commit-msg` and `--kind shape` both report 0 failures and 0 warnings on tree `3f3e1257`. The subject is 49 characters (repo median 44, p90 57), and the page-name prefix matches ef940956's.

VERDICT: ready after the non-blocking changes
