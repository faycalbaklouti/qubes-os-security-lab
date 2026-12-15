# Evidence for the plan: QubesOS/qubes-doc#1788

Collected 14 Dec 2026 by the lane RESUBMIT-CODE-doc. Each line says where it comes from.

## The PR as it is (read anonymously, 13:50 UTC)

- https://github.com/QubesOS/qubes-doc/pull/1788, "Emergency restore v4: verify every part before extracting it [sec:low]", open, head `5a2771e98b55146be282f0da6d1f7cfddbf63c28`, base main `43dfee9c459220c6460312505deecd9e7cc1e681`, one commit, +16/-1 in `user/how-to-guides/backup-emergency-restore-v4.rst`, mergeable, 0 reviews, 0 comments, no labels.
- The page on main: step 3 lines 101-107, step 6 lines 144-145, step 8 lines 195-198: https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/how-to-guides/backup-emergency-restore-v4.rst#L195-L198

## Who wrote the lines of the head

- Step 6 hunk: lane EXP-U28-ver, patch `patches-v2/v2-emergency-restore-verify-first.patch`; its SUMMARY says every step ran on `anthropic/claude-fable-5-2`.
- Step 8 verification command: equal, token for token, to the replacement hunk in `EXP-U28-DOC-GEMINI-REVIEW/VERDICT.md` section 2 (compared with whitespace and line continuations normalised). That lane's transcript on aws2 has 23 assistant messages, all from `ai-gateway gemini/gemini-4-neon`.
- The two sentences around it and the commit: the judge session JQ-EXP-U28-DOC on `anthropic/claude-opus-5-5` (`JUDGE-QUEUE/done/EXP-U28-qubes-doc-emergency-restore-verify-first.md`: "Applied the second-family review's must-fix and recommended fix to step 8").

## How scrypt behaves (run here, Debian 13 container, scrypt 1.3.3-1)

`scratch/scrypt-probe.sh`: a 5 MB file encrypted with `scrypt enc`, one byte changed in the middle.

| Call | Exit status | Output |
|---|---|---|
| `scrypt dec -P good.enc out` | 0 | identical file |
| `scrypt dec -P modified.enc out` | 1, "Input is not valid scrypt-encrypted block" | `out` exists, full size, with the changed data |
| `scrypt dec -P modified.enc > out` | 1, same message | `out` has the full size and the changed data |
| `scrypt dec -P good.enc out` with a wrong passphrase | 1, "Passphrase is incorrect" | no `out` |

So the exit status is reliable, and the output is not: it must not be used before `scrypt` has exited with 0.

## How qvm-backup-restore does it

qubes-core-admin-client main `9bd168a0688eb48ff711a45994b393adcb1d9945`, `qubesadmin/backup/restore.py`:

- lines 1212-1256, `_verify_and_decrypt()`: `p = launch_scrypt('dec', fullname, fulloutput, passphrase)`; `if p.returncode != 0:` it unlinks `fulloutput` and raises; otherwise it unlinks the encrypted input and returns the name of the decrypted file. https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/qubesadmin/backup/restore.py#L1212-L1256
- lines 1584-1587: `filename = self._verify_and_decrypt(filename)` and then `to_extract.put(os.path.join(self.tmpdir, filename))`: each verified part is queued for extraction while later parts are not yet verified.

qubes-core-admin main `54618967645f712a6cab3f412b29584d8a2a75d1`, `qubes/backup.py`: line 339 `self.chunk_size = 100 * 1024 * 1024` (a part is at most 100 MiB); line 211 `command_line = ["scrypt", action, input_name, output_name]` (no `-t`, so each part gets scrypt's default key derivation, which `dec` has to repeat).

## The page's history

- Until October 2020 the page decrypted every part to a file: `echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc $f_dec || break;` and then, in a second step, `find vm1 -name 'private.img.*[0-9]' | sort -V | xargs cat | gzip -d | tar -xv`.
- Commit `ef940956ed543ef58b6c5b8a6d938420d9b78a27` (second commit of qubes-doc#1052, Rusty Bird, 9 Oct 2020), "Emergency restore v4: Don't store decrypted chunks as files": "Instead of storing the verified+decrypted chunks as intermediate files on disk, pipe them straight into decompression+extraction. This saves a lot of disk space and typing." https://github.com/QubesOS/qubes-doc/commit/ef940956ed543ef58b6c5b8a6d938420d9b78a27
- In the review of #1052 Andrew David Wong asked about a removed note and Marek commented on the quoting of the `find` pattern in this loop; nobody raised that piped output is no longer verified. Rusty Bird there: "I considered using `printf '%s\n' vm1/private.img.*.enc`, but if the rescue environment's shell isn't compiled with `printf` as a built-in, this would run into the command-line length limit." So the commands are meant to work in a plain rescue shell.
- Commit `3b550699` (Rusty Bird, 13 Apr 2023, "Emergency backup restore v4 tweaks") added today's step 6 with the same pipe for `qubes.xml`. An earlier form of the page decrypted it to a file (`scrypt dec -P qubes.xml.000.enc qubes.xml.000`, then `tar -i -xvf qubes.xml.000`; added in `78b185ed`, 2019, gone since `9eb7926f`, Nov 2022). Checked with `git log -S` on the page.

## Maintainers on duplicated logic

Marek on QubesOS/qubes-core-admin#999 (https://github.com/QubesOS/qubes-core-admin/pull/999): "This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more." On 14 Dec in the status room about our submissions: "AI-assisted is one thing, but unfiltered LLM output is another".

## Since round 1 (14 Dec, 14:45-15:40 UTC)

The synthetic model run that round 1 saw is replaced by runs on real backups. Files named here are in this folder (`context/`) or in the lane's `proof-work/restore/logs/`.

### The new head

Commit `8fd757e103c1065026e206fa4858e3090180e784`, tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`, parent `43dfee9c`; `git diff --shortstat 43dfee9c`: 1 file changed, 6 insertions(+), 2 deletions(-) (PR head `5a2771e9`: 16 and 1). Council round 2 saw commit `3a711adc` with the same tree; only the commit message changed after it. Step 6 and step 8 each get `tmp=$(mktemp)` before the command and `rm "$tmp"` after it; `scrypt dec` writes to `"$tmp"`, and `gzip` or `cat` reads the file only if `scrypt` succeeded.

### Why not the round 1 form (decrypt to the name next to the encrypted part)

- `symlink-tests.out`: a real backup with one added outer-tar member, a symlink `vm20/private.img.000` (relative or absolute target). The page's step 7 command extracts the link. The round 1 loop then made `scrypt` write the 100 MiB part through it: a 36-byte file outside the backup directory became 104857600 bytes, and the restore ended with status 0 and the right image. With a member `vm20 -> .` in front, a link planted under a fixed name in the current directory was followed the same way.
- `final-form-tests.out`: the same three archives with the commands of the new head: the other file is unchanged, the image is right (sha256 `f44528ba...`), no file is left in `/tmp`.
- `design-tests.out`, part 2, and `consumer-test.out`: with the consumer gone, the page's loop runs `scrypt` once for two parts and stops; the round 1 loop ran it twice; the new head's loop runs it once.
- `timing-bare-metal.out` (measured again at 16:41 UTC, see "Since round 2"): on an idle bare-metal Qubes OS 4.3.2 dom0 with KSM off, one `scrypt dec` of a part made by Qubes OS 4.3.2 took 2.35 to 2.47 s for the 5 KB `qubes.xml` part, a 29 MB part and a 100 MiB part (N = 262144, r = 8, p = 6: key derivation). The form of this change (decrypt the 100 MiB part to a file from `mktemp`, `cat` it, `rm`) took 2.50 to 2.52 s; two `scrypt` runs for the same part took 4.88 to 4.89 s. So a design that verifies with a first `scrypt` run and decrypts with a second one takes twice as long per part. Rounds 1 and 2 saw `timing.out`, measured in a container on a busy virtual machine with KSM switched on: 5.04 to 5.13 s per run, 5.46 s for the file form. The ratio is the same; the absolute figure in those rounds (5.1 s, "about 85 minutes more per 100 GiB") was about twice the bare-metal one (2.4 s, about 40 minutes more per 100 GiB).
- `scrypt121.out`: scrypt 1.2.1 built from the upstream tarball (the RPM link on the page's line 39 answers 404): exit 1 for a modified part and for a wrong passphrase; the new commands restore the untouched backup to the same image and stop at a modified last part.

### Read the Docs build and lint

Python 3.13.18, Sphinx 8.1.3, the two commands of Read the Docs: main `43dfee9c` and the new head each exit 0 with 0 warning or error lines and 205 pages. sphinx-lint 1.1.0 on the page: "No problems found" on both. The restore page has 16 code blocks on main and on the new head; step 6 and step 8 read back from the built HTML as three commands each. `r4.3` has the same file (blob `f8f1763e`) and `git apply --check` succeeds there.

### Restore runs (pass on the final commit `8fd757e1`, 16:26-16:37 UTC; the passes at 15:11 and 15:25 UTC on `3a711adc` gave the same lines)

Three backups of one qube made by `qvm-backup` on Qubes OS 4.3.2 (bare metal, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `scrypt-1.3.3-1.fc41`, KSM off): defaults (gzip), `--no-compress`, `--compress-filter bzip2`; each has `private.img.000.enc` (100 MiB) and `private.img.001.enc`. Restored in a Debian 13 container without network or Qubes tools (scrypt 1.3.3-1, GNU tar 1.35, gzip 1.13, bzip2 1.0.8-6, dash 0.5.12-12, bash 5.2.37). The commands are generated from the page's own code blocks at main, at the new head and at `git revert` of the new head (same tree as main): `00-commands.txt`.

| Run | Page as written | With the change |
|---|---|---|
| untouched backup, gzip, uncompressed, bzip2 (`10-restore.txt`) | restored, exit 0 | the same `private.img` (sha256 `f44528ba...`) and the same `qubes.xml` in all three; no file left in `/tmp` |
| one bit flipped in the first part, 16 gzip and 8 uncompressed runs (`20-`, `21-flips-*.txt`) | a partial `private.img` with changed data, exit 2, in 24 of 24 | no `private.img`, exit 2, in 24 of 24 |
| one bit flipped in the last part, 8 gzip and 8 uncompressed runs | the complete `private.img` with changed data, exit 0, in 16 of 16 | a shortened `private.img` (the first part's data) without a changed byte, exit 2, in 16 of 16 |
| one bit flipped in `qubes.xml.000.enc`, 16 runs (`30-step6.txt`) | a changed `qubes.xml` written and exit 0 in 13 of 16 (2 of them still parse); in 3 gzip rejected the data, exit 2 | no `qubes.xml`, exit 1, in 16 of 16 |
| change reverted, modified last part (`10-restore.txt`) | | the complete image with 1 changed byte again, exit 0 |
| the changed step 8 typed into dash and into bash | | same results in both, modified and untouched |
| wrong passphrase; mistyped directory | | "Passphrase is incorrect" or find's error, exit 2, nothing written, no file left |
| synthetic: a failed last part that holds no file data (`40-last-part-without-data.txt`) | | `scrypt` prints its error, the image is complete and identical, exit 0 |

In total the page's commands extracted modified data in 53 of 56 runs, the changed commands in none.

### Since round 2 (16:00-16:45 UTC)

- The commit message was reworded from the round's non-blocking points; the page did not change (same tree). Answers to every point: `round-2-RESPONSES.md` in this folder.
- `name-with-space-test.out`: two critics suggested quotes around `$f_enc`. With a file named `private.img.000 x.enc` in the backup directory, the commit's command and the quoted variant end the same way: the loop stops at that name, the step exits with status 2, the image holds the first part's data only, no file is left. The commit leaves `$f_enc` as the page has had it since `ef940956`.
- `mktemp-fails.out`: when `mktemp` fails, the commit's quoted `"$tmp"` makes `scrypt` fail ("Cannot open output file") and nothing is extracted. With the quotes removed, `scrypt` writes to its standard output again and 254120960 bytes of a modified part were extracted. So the quotes around `$tmp` are part of the fix.
- `step6-link-test.out`: step 6 of the PR head `5a2771e9` decrypts to `qubes.xml.000` in the working directory. A backup with one added symlink member under that name made it overwrite another file while the step ended with status 0. The commit's step 6 left that file unchanged.
- `timing-bare-metal.out`: the timing, measured again on bare metal with KSM off (figures above).
- Read the Docs' build on `8fd757e1` at 16:18 UTC: exit 0, 0 warning or error lines, 205 pages. `style-check --kind commit-msg` on the new message: 0 failures, 0 warnings.
- The restore runs were repeated on `8fd757e1` (16:26-16:37 UTC): every line of the five logs equals the pass before, apart from time stamps and commit ids. The three backup files have the sha256 sums taken in dom0 when they were made.

### Not part of this change

`lead-outer-tar/lead-test.out` in the lane dir: the page's step 1 and step 7 commands, as they are on main, extract added outer-tar members into the working directory, and step 3 then writes `backup-header.verified` through a planted link. That is its own finding (lane `TRACKER-NOTES.md`, item 1) and is not touched here.
